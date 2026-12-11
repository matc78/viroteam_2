import * as admin from "firebase-admin";
import * as crypto from "crypto";
import { HttpsError, type CallableRequest } from "firebase-functions/v2/https";
import { defineSecret, defineString } from "firebase-functions/params";
import { db, defineDualCallable, defineDualRequest } from "./db";
import { assertCanActForMember } from "./guardians";
import {
  FeeNotFoundError,
  aidLabel,
  creditMemberFeeFromCardPayment,
  generateAndStoreReceipt,
} from "./feePayments";
import { helloAssoCreditsFromWebhook } from "./helloAssoWebhookUtils";
import {
  boundedNetCents,
  normalizeAidInputs,
  remainingDueCents,
} from "./stripeCheckoutUtils";

export {
  inviteGuardian,
  inviteGuardianDev,
  linkGuardian,
  linkGuardianDev,
  revokeGuardian,
  revokeGuardianDev,
  updateGuardianInviteEmail,
  updateGuardianInviteEmailDev,
  extendGuardianInvite,
  extendGuardianInviteDev,
  regenerateGuardianInvite,
  regenerateGuardianInviteDev,
  setEventRsvp,
  setEventRsvpDev,
  markEventSeen,
  markEventSeenDev,
} from "./guardians";

export { sendMemberInvites, sendMemberInvitesDev } from "./memberInvites";

export {
  acceptInvitation,
  acceptInvitationDev,
} from "./acceptInvitation";

export {
  lookupInvitationByCode,
  lookupInvitationByCodeDev,
} from "./invitationLookup";

export {
  createOrRefreshTeamInvite,
  createOrRefreshTeamInviteDev,
  revokeTeamInvite,
  revokeTeamInviteDev,
  acceptTeamInvitation,
  acceptTeamInvitationDev,
} from "./teamInvites";

export { deleteMyAccount, deleteMyAccountDev } from "./deleteAccount";

export {
  scheduleMemberRekeyResume,
  scheduleMemberRekeyResumeDev,
} from "./memberRekeyResume";

export {
  setMemberPermissions,
  setMemberPermissionsDev,
  removeMember,
  removeMemberDev,
} from "./memberAdmin";

export { createClub, createClubDev } from "./createClub";

export { uploadClubLogo, uploadClubLogoDev } from "./uploadClubLogo";

export { onTeamWritten, onTeamWrittenDev } from "./parentTeams";

export {
  onClubCreatedForAnalytics,
  onClubCreatedForAnalyticsDev,
  onUserCreatedForAnalytics,
  onUserCreatedForAnalyticsDev,
} from "./analyticsTriggers";

export {
  onUserWrittenSyncMemberProfile,
  onUserWrittenSyncMemberProfileDev,
} from "./memberProfileSync";

export {
  updateEventConvocations,
  updateEventConvocationsDev,
} from "./eventConvocations";

export {
  applyEventSeriesLifecycle,
  applyEventSeriesLifecycleDev,
} from "./eventSeriesLifecycle";

export {
  sendTrainingFeedback,
  sendTrainingFeedbackDev,
} from "./trainingFeedback";

export {
  previewFederationLink,
  previewFederationLinkDev,
  linkTeamFederation,
  linkTeamFederationDev,
  unlinkTeamFederation,
  unlinkTeamFederationDev,
  refreshTeamFederation,
  refreshTeamFederationDev,
} from "./federation/federationCallables";

export {
  acknowledgePlanningNotice,
  acknowledgePlanningNoticeDev,
  restoreFederationEvent,
  restoreFederationEventDev,
} from "./federation/planningNotices";

export {
  syncFederationMatchDay,
  syncFederationMatchDayDev,
  syncFederationTeams,
  syncFederationTeamsDev,
} from "./federation/federationScheduler";

export {
  createCoachDm,
  createCoachDmDev,
  createCategoryChannel,
  createCategoryChannelDev,
  ensureClubChatSynced,
  ensureClubChatSyncedDev,
  backfillMyAdminClubChats,
  backfillMyAdminClubChatsDev,
  onMemberWrittenForChat,
  onMemberWrittenForChatDev,
  onUserWrittenForChat,
  onUserWrittenForChatDev,
  onClubWrittenForChat,
  onClubWrittenForChatDev,
  onChatMessageCreatedForPush,
  onChatMessageCreatedForPushDev,
  onChatMessageUpdatedPurgeDeleted,
  onChatMessageUpdatedPurgeDeletedDev,
  scheduleSeasonChatPurge,
  scheduleSeasonChatPurgeDev,
} from "./chat";

export {
  registerFcmToken,
  registerFcmTokenDev,
  unregisterFcmToken,
  unregisterFcmTokenDev,
  sendEventPush,
  sendEventPushDev,
  onEventWrittenForPush,
  onEventWrittenForPushDev,
  onAnnouncementCreatedForPush,
  onAnnouncementCreatedForPushDev,
  scheduleEventReminders,
  scheduleEventRemindersDev,
  scheduleMorningEventReminders,
  scheduleMorningEventRemindersDev,
  scheduleFeeReminders,
  scheduleFeeRemindersDev,
  scheduleRsvpNotifyFlush,
  scheduleRsvpNotifyFlushDev,
} from "./notifications";

export {
  createStripeConnectLink,
  createStripeConnectLinkDev,
  getStripeConnectStatus,
  getStripeConnectStatusDev,
  createStripeCheckout,
  createStripeCheckoutDev,
  stripeWebhook,
  stripeWebhookDev,
} from "./stripe";

const helloAssoClientId = defineSecret("HELLOASSO_CLIENT_ID");
const helloAssoClientSecret = defineSecret("HELLOASSO_CLIENT_SECRET");
/** Jeton partagé exigé sur le webhook ; vide/non défini ⇒ webhook désactivé (503). */
const helloAssoWebhookToken = defineSecret("HELLOASSO_WEBHOOK_TOKEN");
const helloAssoApiBase = defineString("HELLOASSO_API_BASE", {
  default: "https://api.helloasso.com",
});

type AidInput = {
  type: string;
  amountCents: number;
  promoCode?: string;
  label?: string;
};

type TokenCache = {
  accessToken: string;
  refreshToken: string;
  expiresAtMs: number;
};

let tokenCache: TokenCache | null = null;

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

/** Jeton du webhook : query `token` ou header `x-webhook-token`. */
function webhookTokenFromRequest(req: {
  query: Record<string, unknown>;
  get: (name: string) => string | undefined;
}): string {
  const fromQuery = req.query.token;
  if (typeof fromQuery === "string" && fromQuery.trim()) {
    return fromQuery.trim();
  }
  const fromHeader = req.get("x-webhook-token");
  return typeof fromHeader === "string" ? fromHeader.trim() : "";
}

/** Comparaison à temps constant (évite les attaques par timing). */
function safeEqual(a: string, b: string): boolean {
  const bufA = Buffer.from(a, "utf8");
  const bufB = Buffer.from(b, "utf8");
  if (bufA.length !== bufB.length) return false;
  return crypto.timingSafeEqual(bufA, bufB);
}

/** Construit initialAmount + terms pour 1× ou 3× (contraintes HelloAsso). */
function buildInstallmentPlan(
  totalCents: number,
  installmentCount: number,
): {
  initialAmount: number;
  terms: { amount: number; date: string }[];
} {
  if (installmentCount === 1) {
    return { initialAmount: totalCents, terms: [] };
  }

  const a = Math.floor(totalCents / 3);
  const b = Math.floor(totalCents / 3);
  const c = totalCents - a - b;

  const d1 = nextInstallmentDate(1);
  const d2 = nextInstallmentDate(2);

  return {
    initialAmount: a,
    terms: [
      { amount: b, date: formatHelloAssoDate(d1) },
      { amount: c, date: formatHelloAssoDate(d2) },
    ],
  };
}

/** Mois + n, jour plafonné à 27 (règle HelloAsso). */
function nextInstallmentDate(monthsAhead: number): Date {
  const now = new Date();
  const year = now.getUTCFullYear();
  const month = now.getUTCMonth() + monthsAhead; // 0-based + offset
  const day = Math.min(now.getUTCDate(), 27);
  return new Date(Date.UTC(year, month, day));
}

function formatHelloAssoDate(d: Date): string {
  const y = d.getUTCFullYear();
  const m = String(d.getUTCMonth() + 1).padStart(2, "0");
  const day = String(d.getUTCDate()).padStart(2, "0");
  return `${y}-${m}-${day}`;
}

async function getHelloAssoAccessToken(): Promise<string> {
  const now = Date.now();
  if (tokenCache && tokenCache.expiresAtMs > now + 60_000) {
    return tokenCache.accessToken;
  }

  const tokenDoc = db().collection("_system").doc("helloasso_oauth");
  const snap = await tokenDoc.get();
  const stored = snap.data();
  if (
    stored?.refreshToken &&
    stored?.accessToken &&
    Number(stored.expiresAtMs) > now + 60_000
  ) {
    tokenCache = {
      accessToken: String(stored.accessToken),
      refreshToken: String(stored.refreshToken),
      expiresAtMs: Number(stored.expiresAtMs),
    };
    return tokenCache.accessToken;
  }

  const body = new URLSearchParams();
  if (stored?.refreshToken) {
    body.set("grant_type", "refresh_token");
    body.set("refresh_token", String(stored.refreshToken));
  } else {
    body.set("grant_type", "client_credentials");
    body.set("client_id", helloAssoClientId.value());
    body.set("client_secret", helloAssoClientSecret.value());
  }

  let tokenRes = await fetch(`${helloAssoApiBase.value()}/oauth2/token`, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body,
  });

  // Refresh expiré → retomber sur client_credentials.
  if (!tokenRes.ok && stored?.refreshToken) {
    const fallback = new URLSearchParams();
    fallback.set("grant_type", "client_credentials");
    fallback.set("client_id", helloAssoClientId.value());
    fallback.set("client_secret", helloAssoClientSecret.value());
    tokenRes = await fetch(`${helloAssoApiBase.value()}/oauth2/token`, {
      method: "POST",
      headers: { "Content-Type": "application/x-www-form-urlencoded" },
      body: fallback,
    });
  }

  if (!tokenRes.ok) {
    const text = await tokenRes.text();
    throw new HttpsError(
      "internal",
      `OAuth HelloAsso échoué: ${text.slice(0, 200)}`,
    );
  }

  const json = (await tokenRes.json()) as {
    access_token: string;
    refresh_token: string;
    expires_in: number;
  };

  tokenCache = {
    accessToken: json.access_token,
    refreshToken: json.refresh_token,
    expiresAtMs: now + json.expires_in * 1000,
  };

  await tokenDoc.set(
    {
      accessToken: tokenCache.accessToken,
      refreshToken: tokenCache.refreshToken,
      expiresAtMs: tokenCache.expiresAtMs,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    { merge: true },
  );

  return tokenCache.accessToken;
}
