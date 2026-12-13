import * as admin from "firebase-admin";
import type { Request } from "firebase-functions/v2/https";
import type { Response } from "express";
import type Stripe from "stripe";
import { db, defineDualRequest } from "../db";
import {
  FeeNotFoundError,
  creditMemberFeeFromCardPayment,
  generateAndStoreReceipt,
} from "../feePayments";

import {
  CHECKOUT_CURRENCY,
  excessRefundGrossCents,
} from "../stripeCheckoutUtils";
import {
  STRIPE_API_VERSION,
  STRIPE_SECRETS,
  connectStatusFromAccount,
  loadStripeSdk,
  stripeCredentials,
} from "./client";
/**
 * Webhook Stripe — seule source de vérité pour marquer un paiement CB.
 * Prod → v2-prod ; `stripeWebhookDev` → v2-dev.
 */
export const {
  prod: stripeWebhook,
  dev: stripeWebhookDev,
} = defineDualRequest(
  { secrets: STRIPE_SECRETS },
  async (req: Request, res: Response) => {
    if (req.method !== "POST") {
      res.status(405).send("Method Not Allowed");
      return;
    }

    const { secretKey, webhookSecret } = stripeCredentials();
    if (!secretKey.startsWith("sk_") || !webhookSecret || webhookSecret === "pending") {
      res.status(503).json({ error: "webhook disabled" });
      return;
    }

    const StripeCtor = loadStripeSdk();
    const stripe = new StripeCtor(secretKey, {
      apiVersion: STRIPE_API_VERSION,
    });

    const signature = req.get("stripe-signature");
    if (!signature) {
      res.status(400).json({ error: "missing signature" });
      return;
    }

    let event: Stripe.Event;
    try {
      const rawBody =
        (req as Request & { rawBody?: Buffer }).rawBody ??
        Buffer.from(JSON.stringify(req.body));
      event = stripe.webhooks.constructEvent(
        rawBody,
        signature,
        webhookSecret,
      );
    } catch (err) {
      console.error("stripeWebhook signature failed", err);
      res.status(400).json({ error: "invalid signature" });
      return;
    }

    try {
      if (event.type === "account.updated") {
        const account = event.data.object as Stripe.Account;
        await handleAccountUpdated(account);
        res.json({ ok: true });
        return;
      }

      if (event.type === "payment_intent.succeeded") {
        const paymentIntent = event.data.object as Stripe.PaymentIntent;
        await handlePaymentIntentSucceeded(stripe, paymentIntent);
        res.json({ ok: true });
        return;
      }

      res.json({ ok: true, ignored: event.type });
    } catch (e) {
      console.error("stripeWebhook error", e);
      res.status(500).json({ error: "webhook failed" });
    }
  },
);


/**
 * Rembourse intégralement un PaymentIntent dont rien n'a été crédité
 * (cotisation déjà réglée entre-temps). Idempotent : clé Stripe dédiée, et
 * la session reste `refund_pending` tant que le remboursement n'a pas
 * abouti, donc un rejeu du webhook le retente.
 */
async function refundUncreditedPaymentIntent(params: {
  stripe: Stripe;
  paymentIntent: Stripe.PaymentIntent;
  clubId: string;
  seasonId: string;
  sessionId: string;
}): Promise<void> {
  const { stripe, paymentIntent, clubId, seasonId, sessionId } = params;
  if (!sessionId) {
    console.error("stripe overpayment without session, refund manually", {
      paymentIntentId: paymentIntent.id,
      clubId,
      seasonId,
    });
    return;
  }
  const sessionRef = db()
    .collection("clubs")
    .doc(clubId)
    .collection("fee_seasons")
    .doc(seasonId)
    .collection("payment_sessions")
    .doc(sessionId);
  const sessionSnap = await sessionRef.get();
  if (sessionSnap.data()?.status !== "refund_pending") return;

  const refund = await stripe.refunds.create(
    {
      payment_intent: paymentIntent.id,
      reason: "duplicate",
      refund_application_fee: true,
      reverse_transfer: true,
    },
    { idempotencyKey: `overpayment_refund_${paymentIntent.id}` },
  );
  await sessionRef.set(
    {
      status: "refunded",
      refundId: refund.id,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    { merge: true },
  );
}


/**
 * Rembourse l'excédent d'un paiement partiellement crédité (deux paiements
 * pour la même cotisation). Rejouable : n'agit que si la session porte
 * `excessRefundStatus: "pending"` ; clé d'idempotence Stripe dédiée. Le
 * montant brut est proratisé (frais de l'excédent rendus au payeur).
 */
async function refundPartialExcess(params: {
  stripe: Stripe;
  paymentIntent: Stripe.PaymentIntent;
  clubId: string;
  seasonId: string;
  sessionId: string;
}): Promise<void> {
  const { stripe, paymentIntent, clubId, seasonId, sessionId } = params;
  if (!sessionId) return;
  const sessionRef = db()
    .collection("clubs")
    .doc(clubId)
    .collection("fee_seasons")
    .doc(seasonId)
    .collection("payment_sessions")
    .doc(sessionId);
  const session = (await sessionRef.get()).data();
  if (session?.excessRefundStatus !== "pending") return;
  const metadataNet = Number(paymentIntent.metadata?.netAmountCents ?? 0);
  const netCents =
    Number.isFinite(metadataNet) && metadataNet > 0
      ? metadataNet
      : Number(session.amountCents ?? 0);
  const refundCents = excessRefundGrossCents({
    excessNetCents: Number(session.excessCents ?? 0),
    netCents,
    grossCents: Number(paymentIntent.amount_received || paymentIntent.amount || 0),
  });
  if (refundCents <= 0) {
    console.error("stripe excess refund: montant incalculable, remboursement manuel", {
      paymentIntentId: paymentIntent.id,
      clubId,
      seasonId,
      sessionId,
    });
    await sessionRef.set(
      { excessRefundStatus: "manual", updatedAt: admin.firestore.FieldValue.serverTimestamp() },
      { merge: true },
    );
    return;
  }
  const refund = await stripe.refunds.create(
    {
      payment_intent: paymentIntent.id,
      amount: refundCents,
      reason: "duplicate",
      refund_application_fee: true,
      reverse_transfer: true,
    },
    { idempotencyKey: `excess_refund_${paymentIntent.id}` },
  );
  await sessionRef.set(
    {
      excessRefundStatus: "refunded",
      excessRefundId: refund.id,
      excessRefundCents: refundCents,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    { merge: true },
  );
}


/**
 * Paiement réussi dont la cotisation est introuvable (même via les anciens
 * ids de fiche) : remboursement intégral (clé d'idempotence dédiée, donc un
 * rejeu du webhook ne rembourse pas deux fois) et trace exploitable dans
 * `_system/stripe_orphan_payments/items/{paymentIntentId}` + la session.
 * Si le remboursement échoue, l'erreur remonte (500) et Stripe rejoue.
 */
async function refundOrphanPaymentIntent(params: {
  stripe: Stripe;
  paymentIntent: Stripe.PaymentIntent;
  clubId: string;
  seasonId: string;
  memberId: string;
  sessionId: string;
}): Promise<void> {
  const { stripe, paymentIntent, clubId, seasonId, memberId, sessionId } = params;
  console.error("stripe payment without fee: remboursement intégral", {
    paymentIntentId: paymentIntent.id,
    clubId,
    seasonId,
    memberId,
  });
  const refund = await stripe.refunds.create(
    {
      payment_intent: paymentIntent.id,
      reason: "requested_by_customer",
      refund_application_fee: true,
      reverse_transfer: true,
    },
    { idempotencyKey: `orphan_refund_${paymentIntent.id}` },
  );
  const now = admin.firestore.FieldValue.serverTimestamp();
  await db()
    .collection("_system")
    .doc("stripe_orphan_payments")
    .collection("items")
    .doc(paymentIntent.id)
    .set(
      {
        clubId,
        seasonId,
        memberId,
        sessionId: sessionId || null,
        amountCents: Number(paymentIntent.amount_received || paymentIntent.amount || 0),
        refundId: refund.id,
        status: "refunded",
        updatedAt: now,
      },
      { merge: true },
    );
  if (sessionId) {
    await db()
      .collection("clubs")
      .doc(clubId)
      .collection("fee_seasons")
      .doc(seasonId)
      .collection("payment_sessions")
      .doc(sessionId)
      .set(
        { status: "refunded", refundReason: "fee_missing", refundId: refund.id, updatedAt: now },
        { merge: true },
      );
  }
}

/** Met à jour le statut Connect du club lié au compte Stripe. */
async function handleAccountUpdated(account: Stripe.Account): Promise<void> {
  let clubId = String(account.metadata?.clubId ?? "").trim();
  if (!clubId) {
    const mapSnap = await db()
      .collection("_system")
      .doc("stripe_accounts")
      .collection("by_account")
      .doc(account.id)
      .get();
    clubId = String(mapSnap.data()?.clubId ?? "").trim();
  }
  if (!clubId) {
    console.warn("stripe account.updated without clubId", account.id);
    return;
  }

  const status = connectStatusFromAccount(account);
  await db()
    .collection("clubs")
    .doc(clubId)
    .set(
      {
        stripeConnectedAccountId: account.id,
        stripeConnectStatus: status,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      },
      { merge: true },
    );
}

/** Crédite la cotisation après PaymentIntent réussi. */
async function handlePaymentIntentSucceeded(
  stripe: Stripe,
  paymentIntent: Stripe.PaymentIntent,
): Promise<void> {
  const metadata = paymentIntent.metadata ?? {};
  const clubId = String(metadata.clubId ?? "");
  const seasonId = String(metadata.seasonId ?? "");
  const memberId = String(metadata.memberId ?? "");
  const sessionId = String(metadata.sessionId ?? "");

  if (!clubId || !seasonId || !memberId) {
    console.warn("payment_intent.succeeded metadata incomplete", paymentIntent.id);
    return;
  }

  // Devise : seul l'EUR est crédité (le checkout ne crée que des PI en EUR ;
  // tout autre cas est une anomalie à investiguer, pas un paiement à créditer).
  const currency = String(paymentIntent.currency ?? "").toLowerCase();
  if (currency !== CHECKOUT_CURRENCY) {
    console.error("payment_intent.succeeded ignored: unexpected currency", {
      paymentIntentId: paymentIntent.id,
      currency,
      clubId,
      seasonId,
      memberId,
    });
    return;
  }

  let amountCents = 0;
  const metadataNet = Number(metadata.netAmountCents ?? 0);
  if (Number.isFinite(metadataNet) && metadataNet > 0) {
    amountCents = Math.round(metadataNet);
  } else if (sessionId) {
    const sessionSnap = await db()
      .collection("clubs")
      .doc(clubId)
      .collection("fee_seasons")
      .doc(seasonId)
      .collection("payment_sessions")
      .doc(sessionId)
      .get();
    const sessionNet = Number(sessionSnap.data()?.amountCents ?? 0);
    if (Number.isFinite(sessionNet) && sessionNet > 0) {
      amountCents = Math.round(sessionNet);
    }
  }
  if (amountCents <= 0) {
    amountCents = Number(
      paymentIntent.amount_received || paymentIntent.amount || 0,
    );
  }
  let credit: Awaited<ReturnType<typeof creditMemberFeeFromCardPayment>>;
  try {
    credit = await creditMemberFeeFromCardPayment({
      clubId,
      seasonId,
      memberId,
      sessionId,
      amountCents,
      externalPaymentId: paymentIntent.id,
      provider: "stripe",
    });
  } catch (error) {
    if (!(error instanceof FeeNotFoundError)) throw error;
    // Cotisation introuvable même via `formerMemberIds` (supprimée, saison
    // effacée…) : rembourser est le plus sûr (le payeur récupère son argent,
    // rien n'est crédité à tort) plutôt qu'un 500 rejoué indéfiniment.
    await refundOrphanPaymentIntent({ stripe, paymentIntent, clubId, seasonId, memberId, sessionId });
    return;
  }
  const { creditedCents, excessCents } = credit;
  const creditedMemberId = credit.memberId;

  if (excessCents > 0) {
    console.warn("stripe payment exceeds remaining due (remboursement de l'excédent)", {
      paymentIntentId: paymentIntent.id,
      clubId,
      seasonId,
      memberId: creditedMemberId,
      creditedCents,
      excessCents,
    });
  }
  // Rejoué aussi quand le crédit a déjà été appliqué (retry webhook après un
  // remboursement en échec) : la session porte l'état `refund_pending`.
  if (creditedCents <= 0) {
    await refundUncreditedPaymentIntent({
      stripe,
      paymentIntent,
      clubId,
      seasonId,
      sessionId,
    });
    await refundPartialExcess({ stripe, paymentIntent, clubId, seasonId, sessionId });
    return;
  }
  await refundPartialExcess({ stripe, paymentIntent, clubId, seasonId, sessionId });

  try {
    const feeRef = db()
      .collection("clubs")
      .doc(clubId)
      .collection("fee_seasons")
      .doc(seasonId)
      .collection("member_fees")
      .doc(creditedMemberId);
    const receiptUrl = await generateAndStoreReceipt({
      clubId,
      seasonId,
      memberId: creditedMemberId,
      amountCents: creditedCents,
      externalPaymentId: paymentIntent.id,
      providerLabel: "encaissement confirmé (Stripe)",
    });
    if (receiptUrl) {
      await feeRef.set({ receiptUrl }, { merge: true });
    }
  } catch (e) {
    console.error("stripe receipt generation failed", e);
  }
}
