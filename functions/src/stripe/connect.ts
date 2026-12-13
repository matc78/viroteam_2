import * as admin from "firebase-admin";
import { HttpsError, type CallableRequest } from "firebase-functions/v2/https";
import { db, defineDualCallable } from "../db";
import { requireString, requireUid } from "../common";
import { assertPermission } from "../permissions";
import { PERMISSION_ADMIN } from "../permissionsCatalog";
import {
  STRIPE_SECRETS,
  connectStatusFromAccount,
  mapStripeCallableError,
  stripeClient,
  stripeCredentials,
  type StripeConnectStatus,
} from "./client";

/**
 * API Accounts v2 (création comptes Connect).
 * Le SDK stripe@17 n'expose pas encore `v2.core.accounts` — appels HTTP directs.
 */
const STRIPE_ACCOUNTS_V2_VERSION = "2026-01-28.clover";
type StripeV2Account = {
  id: string;
};
/**
 * Appel HTTP Accounts v2 (création token / compte).
 * En live, les account tokens exigent la clé publishable.
 */
async function stripeAccountsV2Request<T>(
  path: string,
  body: Record<string, unknown>,
  authKey: string,
): Promise<T> {
  const response = await fetch(`https://api.stripe.com${path}`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${authKey}`,
      "Content-Type": "application/json",
      "Stripe-Version": STRIPE_ACCOUNTS_V2_VERSION,
    },
    body: JSON.stringify(body),
  });
  const payload = (await response.json()) as Record<string, unknown>;
  if (!response.ok) {
    const err = payload.error as { message?: string; code?: string } | undefined;
    const message =
      (typeof err?.message === "string" && err.message) ||
      (typeof payload.message === "string" && payload.message) ||
      `Stripe Accounts v2 ${response.status}`;
    const code = typeof err?.code === "string" ? err.code : undefined;
    const wrapped = new Error(message) as Error & { code?: string };
    if (code) wrapped.code = code;
    throw wrapped;
  }
  return payload as T;
}

/**
 * Crée un compte Connect Express-équivalent via Accounts v2.
 * FR (PSD2) : passe par un account_token avant le create.
 */
async function createExpressConnectedAccountV2(params: {
  clubId: string;
  clubName: string;
  contactEmail?: string;
}): Promise<StripeV2Account> {
  const { secretKey, publishableKey } = stripeCredentials();
  if (!publishableKey || !publishableKey.startsWith("pk_")) {
    throw new HttpsError(
      "failed-precondition",
      "Clé publique Stripe non configurée pour cet environnement",
    );
  }

  const displayName = params.clubName.trim() || `Club ${params.clubId}`;
  const contactEmail =
    params.contactEmail?.trim() || `club-${params.clubId}@connect.viroteam.app`;

  // Token côté publishable (obligatoire en live / FR PSD2).
  // Ne pas accepter le ToS ici : avec Express, Stripe collecte les requirements
  // (sinon : "cannot accept the Terms of Service on behalf of accounts…").
  const accountToken = await stripeAccountsV2Request<{ id: string }>(
    "/v2/core/account_tokens",
    {
      contact_email: contactEmail,
      display_name: displayName,
      identity: {
        entity_type: "company",
        business_details: {
          registered_name: displayName,
        },
      },
    },
    publishableKey,
  );

  // Express dashboard exige fees + losses = application (équivalent Express v1).
  return stripeAccountsV2Request<StripeV2Account>(
    "/v2/core/accounts",
    {
      account_token: accountToken.id,
      identity: { country: "fr" },
      dashboard: "express",
      defaults: {
        currency: "eur",
        responsibilities: {
          fees_collector: "application",
          losses_collector: "application",
        },
      },
      configuration: {
        merchant: {
          capabilities: {
            card_payments: { requested: true },
          },
        },
        // Destination charges : le club reçoit un transfer (pas MoR du PaymentIntent).
        recipient: {
          capabilities: {
            stripe_balance: {
              stripe_transfers: { requested: true },
            },
          },
        },
      },
      metadata: { clubId: params.clubId },
      include: [
        "configuration.merchant",
        "configuration.recipient",
        "identity",
        "requirements",
      ],
    },
    secretKey,
  );
}

/**
 * Crée / reprend l'onboarding Stripe Connect Express pour le club (admin).
 * Renvoie l'URL Account Link ; ne marque jamais une cotisation payée.
 */
export const {
  prod: createStripeConnectLink,
  dev: createStripeConnectLinkDev,
} = defineDualCallable(
  { secrets: STRIPE_SECRETS },
  async (request: CallableRequest) => {
    const uid = requireUid(request);
    const clubId = requireString(request.data?.clubId, "clubId");
    const returnUrl = requireString(request.data?.returnUrl, "returnUrl");
    const refreshUrl = requireString(request.data?.refreshUrl, "refreshUrl");

    const { club } = await assertPermission(clubId, uid, PERMISSION_ADMIN);
    const stripe = stripeClient();
    const clubRef = db().collection("clubs").doc(clubId);

    try {
      let accountId = String(club.stripeConnectedAccountId ?? "").trim();
      if (!accountId) {
        const clubName =
          typeof club.name === "string" && club.name.trim()
            ? club.name.trim()
            : clubId;
        const contactEmail =
          typeof request.auth?.token?.email === "string"
            ? request.auth.token.email
            : undefined;
        const account = await createExpressConnectedAccountV2({
          clubId,
          clubName,
          contactEmail,
        });
        accountId = account.id;
        await clubRef.set(
          {
            stripeConnectedAccountId: accountId,
            stripeConnectStatus: "pending",
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          },
          { merge: true },
        );
        await db()
          .collection("_system")
          .doc("stripe_accounts")
          .collection("by_account")
          .doc(accountId)
          .set(
            {
              clubId,
              createdAt: admin.firestore.FieldValue.serverTimestamp(),
            },
            { merge: true },
          );
      }

      const accountLink = await stripe.accountLinks.create({
        account: accountId,
        refresh_url: refreshUrl,
        return_url: returnUrl,
        type: "account_onboarding",
      });

      return {
        ok: true,
        url: accountLink.url,
        accountId,
        status: "pending" as StripeConnectStatus,
      };
    } catch (error) {
      throw mapStripeCallableError(error, "Impossible de lancer Stripe Connect");
    }
  },
);


/**
 * Rafraîchit le statut Connect Stripe du club (admin) depuis l'API Stripe.
 */
export const {
  prod: getStripeConnectStatus,
  dev: getStripeConnectStatusDev,
} = defineDualCallable(
  { secrets: STRIPE_SECRETS },
  async (request: CallableRequest) => {
    const uid = requireUid(request);
    const clubId = requireString(request.data?.clubId, "clubId");
    const { club } = await assertPermission(clubId, uid, PERMISSION_ADMIN);
    const accountId = String(club.stripeConnectedAccountId ?? "").trim();

    if (!accountId) {
      return {
        ok: true,
        status: "not_connected" as StripeConnectStatus,
        accountId: null,
        chargesEnabled: false,
        detailsSubmitted: false,
      };
    }

    const stripe = stripeClient();
    const account = await stripe.accounts.retrieve(accountId);
    const status = connectStatusFromAccount(account);

    await db()
      .collection("clubs")
      .doc(clubId)
      .set(
        {
          stripeConnectStatus: status,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true },
      );

    return {
      ok: true,
      status,
      accountId,
      chargesEnabled: Boolean(account.charges_enabled),
      detailsSubmitted: Boolean(account.details_submitted),
    };
  },
);
