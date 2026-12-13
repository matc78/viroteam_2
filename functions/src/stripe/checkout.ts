import * as admin from "firebase-admin";
import { HttpsError, type CallableRequest } from "firebase-functions/v2/https";
import type Stripe from "stripe";
import { db, defineDualCallable } from "../db";
import { requireString, requireUid } from "../common";
import { assertCanActForMember } from "../guardians";
import { aidLabel } from "../feePayments";
import { cardFeeCentsFromNet, cardGrossCentsFromNet } from "../stripeFees";
import {
  boundedNetCents,
  CANCELABLE_PAYMENT_INTENT_STATUSES,
  CHECKOUT_CURRENCY,
  mergeFeeAids,
  normalizeAidInputs,
  remainingDueCents,
} from "../stripeCheckoutUtils";

import { STRIPE_SECRETS, stripeClient, stripeCredentials } from "./client";
/**
 * Crée un PaymentIntent Stripe (destination charge) après aides.
 * Ne marque jamais la cotisation payée — réservé au webhook.
 */
export const {
  prod: createStripeCheckout,
  dev: createStripeCheckoutDev,
} = defineDualCallable(
  { secrets: STRIPE_SECRETS },
  async (request: CallableRequest) => {
    const uid = requireUid(request);
    const clubId = requireString(request.data?.clubId, "clubId");
    const seasonId = requireString(request.data?.seasonId, "seasonId");
    const memberId = requireString(request.data?.memberId, "memberId");
    const clientAmountCents = Number(request.data?.amountCents ?? 0);
    // Devise : `eur` imposée côté serveur. Toute autre valeur est refusée
    // (le webhook re-vérifie la devise du PaymentIntent avant de créditer).
    const currencyRaw = String(request.data?.currency ?? CHECKOUT_CURRENCY)
      .trim()
      .toLowerCase();
    if (currencyRaw && currencyRaw !== CHECKOUT_CURRENCY) {
      throw new HttpsError("invalid-argument", "Devise non supportée (EUR uniquement)");
    }
    const currency = CHECKOUT_CURRENCY;

    await assertCanActForMember({
      clubId,
      memberId,
      uid,
      permission: "canPay",
    });

    if (!Number.isFinite(clientAmountCents) || clientAmountCents < 0) {
      throw new HttpsError("invalid-argument", "Montant invalide");
    }

    const clubSnap = await db().collection("clubs").doc(clubId).get();
    if (!clubSnap.exists) {
      throw new HttpsError("not-found", "Club introuvable");
    }
    const club = clubSnap.data()!;
    const connectedAccountId = String(
      club.stripeConnectedAccountId ?? "",
    ).trim();
    const connectStatus = String(club.stripeConnectStatus ?? "");
    const onlineEnabled = club.onlinePaymentEnabled === true;

    if (!onlineEnabled) {
      throw new HttpsError(
        "failed-precondition",
        "Paiement en ligne désactivé pour ce club",
      );
    }
    if (!connectedAccountId || connectStatus !== "complete") {
      throw new HttpsError(
        "failed-precondition",
        "Compte Stripe du club non prêt (Connect)",
      );
    }

    const feeRef = db()
      .collection("clubs")
      .doc(clubId)
      .collection("fee_seasons")
      .doc(seasonId)
      .collection("member_fees")
      .doc(memberId);
    const feeSnap = await feeRef.get();
    if (!feeSnap.exists) {
      throw new HttpsError("not-found", "Cotisation introuvable");
    }
    const fee = feeSnap.data()!;

    // Reste dû recalculé côté serveur : le client ne choisit pas le montant,
    // il peut seulement payer une partie (min(clientNet, resteDû)).
    const seasonSnap = await db()
      .collection("clubs")
      .doc(clubId)
      .collection("fee_seasons")
      .doc(seasonId)
      .get();
    const tiers =
      (seasonSnap.data()?.tiers as { tierId?: unknown; amountCents?: unknown }[] | undefined) ?? [];
    const tier = tiers.find((t) => String(t.tierId ?? "") === String(fee.tierId ?? ""));
    const remainingCents = remainingDueCents({
      tierAmountCents: Number(tier?.amountCents ?? 0),
      feeStatus: typeof fee.status === "string" ? fee.status : undefined,
      amountPaidCents: fee.amountPaidCents,
      aids: fee.aids,
    });
    const netCents = boundedNetCents(clientAmountCents, remainingCents);
    const aids = normalizeAidInputs(request.data?.aids, remainingCents);

    if (netCents <= 0 && aids.length === 0) {
      throw new HttpsError(
        "failed-precondition",
        remainingCents <= 0
          ? "Cotisation déjà réglée"
          : "Montant invalide",
      );
    }

    const sessionRef = db()
      .collection("clubs")
      .doc(clubId)
      .collection("fee_seasons")
      .doc(seasonId)
      .collection("payment_sessions")
      .doc();

    const now = admin.firestore.Timestamp.now();
    const aidDocs = aids.map((a, index) => ({
      id: `${sessionRef.id}_${index}`,
      type: a.type,
      label: a.label ?? aidLabel(a.type),
      amountCents: a.amountCents,
      status: "pending_proof",
      promoCode: a.promoCode,
      createdAt: now,
    }));

    if (netCents <= 0) {
      await feeRef.set(
        {
          aids: mergeFeeAids(fee.aids, aidDocs, sessionRef.id),
          status: "partiel",
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true },
      );
      return {
        ok: true,
        sessionId: sessionRef.id,
        clientSecret: null,
        publishableKey: null,
        paymentIntentId: null,
        message: "Aides enregistrées — en attente de justificatif",
      };
    }

    const stripe = stripeClient();
    // Verrou sur la cotisation : deux checkouts simultanés ne peuvent pas
    // chacun annuler / créer un PaymentIntent (deux PI encaissables).
    const lockedFee = await acquireCheckoutLock(feeRef, sessionRef.id);
    try {
      return await createLockedPaymentIntent({
        stripe,
        feeRef,
        fee: lockedFee,
        sessionRef,
        netCents,
        aidDocs,
        club,
        clubId,
        seasonId,
        memberId,
        connectedAccountId,
        currency,
        uid,
      });
    } finally {
      await releaseCheckoutLock(feeRef, sessionRef.id);
    }
  },
);


/** Durée de validité d'un verrou de checkout (au-delà : verrou orphelin). */
const CHECKOUT_LOCK_TTL_MS = 60_000;

/**
 * Pose `checkoutLock` sur la cotisation (transaction) et renvoie ses données
 * fraîches. Refuse si un autre checkout tient un verrou récent.
 */
async function acquireCheckoutLock(
  feeRef: admin.firestore.DocumentReference,
  sessionId: string,
): Promise<admin.firestore.DocumentData> {
  return db().runTransaction(async (tx) => {
    const snap = await tx.get(feeRef);
    if (!snap.exists) {
      throw new HttpsError("not-found", "Cotisation introuvable");
    }
    const data = snap.data()!;
    const lockAt = data.checkoutLock?.at as admin.firestore.Timestamp | undefined;
    const lockAge = lockAt?.toMillis ? Date.now() - lockAt.toMillis() : Infinity;
    if (data.checkoutLock && lockAge < CHECKOUT_LOCK_TTL_MS) {
      throw new HttpsError(
        "failed-precondition",
        "Un paiement est déjà en cours de préparation pour cette cotisation — réessaie dans un instant",
      );
    }
    tx.update(feeRef, {
      checkoutLock: { sessionId, at: admin.firestore.Timestamp.now() },
    });
    return data;
  });
}

/** Retire `checkoutLock` s'il appartient encore à [sessionId] (best-effort). */
async function releaseCheckoutLock(
  feeRef: admin.firestore.DocumentReference,
  sessionId: string,
): Promise<void> {
  try {
    await db().runTransaction(async (tx) => {
      const snap = await tx.get(feeRef);
      if (snap.get("checkoutLock.sessionId") !== sessionId) return;
      tx.update(feeRef, { checkoutLock: admin.firestore.FieldValue.delete() });
    });
  } catch (error) {
    // Le verrou expire de lui-même après CHECKOUT_LOCK_TTL_MS.
    console.error("releaseCheckoutLock failed", { sessionId, error });
  }
}

/**
 * Sous verrou : annule le PaymentIntent précédent s'il est annulable, crée le
 * nouveau (clé d'idempotence = session) et l'enregistre sur la session et la
 * cotisation.
 */
async function createLockedPaymentIntent(params: {
  stripe: Stripe;
  feeRef: admin.firestore.DocumentReference;
  fee: admin.firestore.DocumentData;
  sessionRef: admin.firestore.DocumentReference;
  netCents: number;
  aidDocs: Record<string, unknown>[];
  club: admin.firestore.DocumentData;
  clubId: string;
  seasonId: string;
  memberId: string;
  connectedAccountId: string;
  currency: string;
  uid: string;
}): Promise<Record<string, unknown>> {
  const {
    stripe,
    feeRef,
    fee,
    sessionRef,
    netCents,
    aidDocs,
    club,
    clubId,
    seasonId,
    memberId,
    connectedAccountId,
    currency,
    uid,
  } = params;
  await releasePreviousPaymentIntent({
    stripe,
    fee,
    feeRef,
  });

  const grossCents = cardGrossCentsFromNet(netCents);
  const applicationFeeCents = cardFeeCentsFromNet(netCents);

  const { publishableKey } = stripeCredentials();
  if (!publishableKey || !publishableKey.startsWith("pk_")) {
    throw new HttpsError(
      "failed-precondition",
      "Clé publique Stripe non configurée pour cet environnement",
    );
  }

  const clubName =
    typeof club.name === "string" && club.name.trim()
      ? club.name.trim()
      : clubId;

  const paymentIntent = await stripe.paymentIntents.create({
    amount: grossCents,
    currency,
    automatic_payment_methods: { enabled: true },
    transfer_data: {
      destination: connectedAccountId,
    },
    application_fee_amount: applicationFeeCents,
    description: `Cotisation ${clubName}`.slice(0, 250),
    metadata: {
      sessionId: sessionRef.id,
      clubId,
      seasonId,
      memberId,
      provider: "stripe",
      netAmountCents: String(netCents),
      applicationFeeCents: String(applicationFeeCents),
    },
  }, { idempotencyKey: `checkout_${sessionRef.id}` });

  if (!paymentIntent.client_secret) {
    throw new HttpsError(
      "internal",
      "Stripe n'a pas renvoyé de client_secret",
    );
  }

  await sessionRef.set({
    clubId,
    seasonId,
    memberId,
    amountCents: netCents,
    grossAmountCents: grossCents,
    applicationFeeCents,
    installmentCount: 1,
    aids: aidDocs,
    status: "pending",
    paymentIntentId: paymentIntent.id,
    provider: "stripe",
    createdBy: uid,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  await feeRef.set(
    {
      aids: mergeFeeAids(fee.aids, aidDocs, sessionRef.id),
      paymentIntentId: paymentIntent.id,
      installmentCount: 1,
      paymentProvider: "stripe",
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    { merge: true },
  );

  return {
    ok: true,
    sessionId: sessionRef.id,
    paymentIntentId: paymentIntent.id,
    clientSecret: paymentIntent.client_secret,
    publishableKey,
  };
}


/**
 * Un seul PaymentIntent ouvert par cotisation : avant d'en créer un nouveau,
 * annule le précédent s'il n'a rien débité. Refuse si le précédent est en
 * cours de traitement ou réussi mais pas encore crédité (webhook en route),
 * sinon les deux pourraient être encaissés.
 */
async function releasePreviousPaymentIntent(params: {
  stripe: Stripe;
  fee: admin.firestore.DocumentData;
  feeRef: admin.firestore.DocumentReference;
}): Promise<void> {
  const { stripe, fee, feeRef } = params;
  const previousId = String(fee.paymentIntentId ?? "").trim();
  if (!previousId) return;
  const applied = (fee.appliedExternalPaymentIds as string[] | undefined) ?? [];
  if (applied.includes(previousId)) return;

  const previous = await stripe.paymentIntents.retrieve(previousId);
  if (previous.status === "canceled") return;
  if (CANCELABLE_PAYMENT_INTENT_STATUSES.has(previous.status)) {
    await stripe.paymentIntents.cancel(previousId, {
      cancellation_reason: "duplicate",
    });
    const previousSessionId = String(previous.metadata?.sessionId ?? "").trim();
    if (previousSessionId) {
      await feeRef.parent.parent!
        .collection("payment_sessions")
        .doc(previousSessionId)
        .set(
          {
            status: "canceled",
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          },
          { merge: true },
        );
    }
    return;
  }
  throw new HttpsError(
    "failed-precondition",
    "Un paiement est déjà en cours de traitement pour cette cotisation",
  );
}
