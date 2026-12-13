/**
 * Requête `helloAssoWebhook` — seule source de vérité pour marquer un
 * paiement CB. Configurer l'URL dans Mon Compte > Intégrations et API.
 */
import * as admin from "firebase-admin";
import { db, defineDualRequest } from "../db";
import {
  FeeNotFoundError,
  creditMemberFeeFromCardPayment,
  generateAndStoreReceipt,
} from "../feePayments";
import { helloAssoCreditsFromWebhook } from "../helloAssoWebhookUtils";
import {
  helloAssoClientId,
  helloAssoClientSecret,
  helloAssoWebhookToken,
  safeEqual,
  webhookTokenFromRequest,
} from "./client";

/**
 * Webhook HelloAsso — seule source de vérité pour marquer un paiement CB.
 * Configurer l'URL dans Mon Compte > Intégrations et API (Order + Payment).
 * Prod → v2-prod ; `helloAssoWebhookDev` → v2-dev.
 */
export const {
  prod: helloAssoWebhook,
  dev: helloAssoWebhookDev,
} = defineDualRequest(
  {
    secrets: [helloAssoClientId, helloAssoClientSecret, helloAssoWebhookToken],
  },
  async (req, res) => {
    if (req.method !== "POST") {
      res.status(405).send("Method Not Allowed");
      return;
    }

    // Verrou : pas de secret ⇒ webhook désactivé ; mauvais jeton ⇒ 401.
    const expectedToken = helloAssoWebhookToken.value().trim();
    if (!expectedToken) {
      res.status(503).json({ error: "webhook disabled" });
      return;
    }
    const providedToken = webhookTokenFromRequest(req);
    if (!providedToken || !safeEqual(providedToken, expectedToken)) {
      res.status(401).json({ error: "unauthorized" });
      return;
    }

    try {
      const eventType = String(
        req.body?.eventType ?? req.body?.data?.eventType ?? "",
      );
      const data = (req.body?.data ?? req.body ?? {}) as Record<
        string,
        unknown
      >;

      // Accepter Order (commande créée) et Payment (paiement autorisé).
      if (eventType && eventType !== "Order" && eventType !== "Payment") {
        res.json({ ok: true, ignored: eventType });
        return;
      }

      const metadata =
        (data.metadata as Record<string, unknown> | undefined) ??
        ((data.order as Record<string, unknown> | undefined)?.metadata as
          | Record<string, unknown>
          | undefined) ??
        {};

      const clubId = String(metadata.clubId ?? "");
      const seasonId = String(metadata.seasonId ?? "");
      const memberId = String(metadata.memberId ?? "");
      const sessionId = String(metadata.sessionId ?? "");

      if (!clubId || !seasonId || !memberId) {
        // Fallback : retrouver via checkoutIntentId / session
        res.status(200).json({
          ok: true,
          warning: "metadata incomplete — ignored",
        });
        return;
      }

      // Seuls les paiements explicitement autorisés, au montant numérique,
      // sont crédités, chacun sous son id (jamais le total d'une commande
      // en 3 fois, jamais un `state` vide) : voir helloAssoWebhookUtils.ts.
      const credits = helloAssoCreditsFromWebhook(eventType, data);
      if (credits.length === 0) {
        res.json({ ok: true, ignored: "no authorized payment" });
        return;
      }
      const orderObj = data.order as Record<string, unknown> | undefined;
      const externalOrderId = String(
        orderObj?.id ?? (eventType === "Order" ? data.id : "") ?? "",
      ).trim();

      for (const credit of credits) {
        let result: Awaited<ReturnType<typeof creditMemberFeeFromCardPayment>>;
        try {
          result = await creditMemberFeeFromCardPayment({
            clubId,
            seasonId,
            memberId,
            sessionId,
            amountCents: credit.amountCents,
            externalPaymentId: credit.externalPaymentId,
            externalOrderId: externalOrderId || undefined,
            provider: "helloasso",
          });
        } catch (error) {
          if (!(error instanceof FeeNotFoundError)) throw error;
          // Pas de remboursement automatique HelloAsso : trace exploitable
          // (un 500 serait rejoué indéfiniment sans issue).
          console.error("helloAssoWebhook: cotisation introuvable", {
            clubId,
            seasonId,
            memberId,
            externalPaymentId: credit.externalPaymentId,
          });
          await db()
            .collection("_system")
            .doc("helloasso_orphan_payments")
            .collection("items")
            .doc(credit.externalPaymentId)
            .set(
              {
                clubId,
                seasonId,
                memberId,
                sessionId: sessionId || null,
                amountCents: credit.amountCents,
                status: "refund_manual",
                updatedAt: admin.firestore.FieldValue.serverTimestamp(),
              },
              { merge: true },
            );
          continue;
        }

        // Reçu PDF (best-effort, hors transaction).
        if (result.creditedCents > 0) {
          try {
            const receiptUrl = await generateAndStoreReceipt({
              clubId,
              seasonId,
              memberId: result.memberId,
              amountCents: result.creditedCents,
              externalPaymentId: credit.externalPaymentId,
              providerLabel: "encaissement confirmé (HelloAsso)",
            });
            if (receiptUrl) {
              await db()
                .collection("clubs")
                .doc(clubId)
                .collection("fee_seasons")
                .doc(seasonId)
                .collection("member_fees")
                .doc(result.memberId)
                .set({ receiptUrl }, { merge: true });
            }
          } catch (e) {
            console.error("receipt generation failed", e);
          }
        }
      }

      res.json({ ok: true });
    } catch (e) {
      console.error("helloAssoWebhook error", e);
      res.status(500).json({ error: "webhook failed" });
    }
  },
);
