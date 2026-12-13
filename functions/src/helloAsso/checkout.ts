/**
 * Callable `createHelloAssoCheckout` — checkout HelloAsso (1× ou 3×) après
 * application des aides déclarées. Ne marque jamais la cotisation payée.
 */
import * as admin from "firebase-admin";
import {
  HttpsError,
  type CallableRequest,
} from "firebase-functions/v2/https";
import { db, defineDualCallable } from "../db";
import { assertCanActForMember } from "../guardians";
import { aidLabel } from "../feePayments";
import {
  boundedNetCents,
  normalizeAidInputs,
  remainingDueCents,
} from "../stripeCheckoutUtils";
import {
  buildInstallmentPlan,
  getHelloAssoAccessToken,
  helloAssoApiBase,
  helloAssoClientId,
  helloAssoClientSecret,
  type AidInput,
} from "./client";

/**
 * Crée un checkout HelloAsso (1× ou 3×) après application des aides déclarées.
 * Ne marque jamais la cotisation payée — réservé au webhook.
 * Prod → v2-prod ; `createHelloAssoCheckoutDev` → v2-dev.
 */
export const {
  prod: createHelloAssoCheckout,
  dev: createHelloAssoCheckoutDev,
} = defineDualCallable(
  { secrets: [helloAssoClientId, helloAssoClientSecret] },
  async (request: CallableRequest) => {
    if (!request.auth?.uid) {
      throw new HttpsError("unauthenticated", "Connexion requise");
    }

    const clubId = request.data?.clubId as string | undefined;
    const seasonId = request.data?.seasonId as string | undefined;
    const memberId = request.data?.memberId as string | undefined;
    const amountCents = Number(request.data?.amountCents ?? 0);
    const installmentCount = Number(request.data?.installmentCount ?? 1);
    const aids = (request.data?.aids as AidInput[] | undefined) ?? [];
    const returnUrl =
      (request.data?.returnUrl as string | undefined) ??
      "https://viroteam.app/payment/return";
    const backUrl =
      (request.data?.backUrl as string | undefined) ?? returnUrl;
    const errorUrl =
      (request.data?.errorUrl as string | undefined) ?? returnUrl;

    const callerUid = request.auth?.uid;
    if (!callerUid) {
      throw new HttpsError("unauthenticated", "Connexion requise");
    }
    if (!clubId || !seasonId || !memberId) {
      throw new HttpsError(
        "invalid-argument",
        "clubId, seasonId et memberId requis",
      );
    }

    await assertCanActForMember({
      clubId,
      memberId,
      uid: callerUid,
      permission: "canPay",
    });

    if (amountCents < 0) {
      throw new HttpsError("invalid-argument", "Montant invalide");
    }
    if (installmentCount !== 1 && installmentCount !== 3) {
      throw new HttpsError(
        "invalid-argument",
        "installmentCount doit être 1 ou 3",
      );
    }

    const clubSnap = await db().collection("clubs").doc(clubId).get();
    if (!clubSnap.exists) {
      throw new HttpsError("not-found", "Club introuvable");
    }
    const club = clubSnap.data()!;
    const orgSlug = club.helloAssoOrganizationSlug as string | undefined;
    if (!orgSlug) {
      throw new HttpsError(
        "failed-precondition",
        "Slug HelloAsso du club manquant (helloAssoOrganizationSlug)",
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

    const sessionRef = db()
      .collection("clubs")
      .doc(clubId)
      .collection("fee_seasons")
      .doc(seasonId)
      .collection("payment_sessions")
      .doc();

    // Reste dû recalculé côté serveur (comme le checkout Stripe) : le montant
    // client n'est qu'un paiement partiel borné, les aides aussi.
    const fee = feeSnap.data()!;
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

    const now = admin.firestore.Timestamp.now();
    const aidDocs = normalizeAidInputs(aids, remainingCents).map((a, index) => ({
      id: `${sessionRef.id}_${index}`,
      type: a.type,
      label: a.label ?? aidLabel(a.type),
      amountCents: a.amountCents,
      status: "pending_proof",
      promoCode: a.promoCode,
      createdAt: now,
    }));

    const cardAmount = boundedNetCents(amountCents, remainingCents);
    if (cardAmount <= 0 && aidDocs.length === 0) {
      throw new HttpsError(
        "failed-precondition",
        remainingCents <= 0 ? "Cotisation déjà réglée" : "Montant invalide",
      );
    }
    if (cardAmount <= 0) {
      // Aides seules : on enregistre les justificatifs sans checkout CB.
      const existingAids =
        (feeSnap.data()?.aids as Record<string, unknown>[] | undefined) ?? [];
      await feeRef.set(
        {
          aids: [...existingAids, ...aidDocs],
          status: "partiel",
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true },
      );
      return {
        ok: true,
        sessionId: sessionRef.id,
        redirectUrl: null,
        message: "Aides enregistrées — en attente de justificatif",
      };
    }

    const { initialAmount, terms } = buildInstallmentPlan(
      cardAmount,
      installmentCount,
    );

    const accessToken = await getHelloAssoAccessToken();
    const itemName = `Cotisation ${club.name ?? clubId}`.slice(0, 250);

    const checkoutBody: Record<string, unknown> = {
      totalAmount: cardAmount,
      initialAmount,
      itemName,
      backUrl,
      errorUrl,
      returnUrl,
      containsDonation: false,
      metadata: {
        sessionId: sessionRef.id,
        clubId,
        seasonId,
        memberId,
        provider: "helloasso",
      },
    };
    if (terms.length > 0) {
      checkoutBody.terms = terms;
    }

    const checkoutRes = await fetch(
      `${helloAssoApiBase.value()}/v5/organizations/${encodeURIComponent(orgSlug)}/checkout-intents`,
      {
        method: "POST",
        headers: {
          Authorization: `Bearer ${accessToken}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify(checkoutBody),
      },
    );

    if (!checkoutRes.ok) {
      const errText = await checkoutRes.text();
      throw new HttpsError(
        "internal",
        `HelloAsso checkout échoué (${checkoutRes.status}): ${errText.slice(0, 300)}`,
      );
    }

    const checkoutJson = (await checkoutRes.json()) as {
      id?: number | string;
      redirectUrl?: string;
    };

    if (!checkoutJson.redirectUrl) {
      throw new HttpsError(
        "internal",
        "HelloAsso n'a pas renvoyé redirectUrl",
      );
    }

    await sessionRef.set({
      clubId,
      seasonId,
      memberId,
      amountCents: cardAmount,
      installmentCount,
      aids: aidDocs,
      status: "pending",
      checkoutIntentId: String(checkoutJson.id ?? ""),
      createdBy: request.auth.uid,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    const existingAids =
      (feeSnap.data()?.aids as Record<string, unknown>[] | undefined) ?? [];
    await feeRef.set(
      {
        aids: aidDocs.length > 0 ? [...existingAids, ...aidDocs] : existingAids,
        checkoutIntentId: String(checkoutJson.id ?? ""),
        installmentCount,
        paymentProvider: "helloasso",
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      },
      { merge: true },
    );

    return {
      ok: true,
      sessionId: sessionRef.id,
      checkoutIntentId: String(checkoutJson.id ?? ""),
      redirectUrl: checkoutJson.redirectUrl,
    };
  },
);
