import { defineSecret } from "firebase-functions/params";
import { HttpsError } from "firebase-functions/v2/https";
import type Stripe from "stripe";
import { isProdDatabase } from "../db";
const stripeSecretKeyTest = defineSecret("STRIPE_SECRET_KEY_TEST");
const stripeSecretKeyLive = defineSecret("STRIPE_SECRET_KEY_LIVE");
const stripeWebhookSecretTest = defineSecret("STRIPE_WEBHOOK_SECRET_TEST");
const stripeWebhookSecretLive = defineSecret("STRIPE_WEBHOOK_SECRET_LIVE");
const stripePublishableKeyTest = defineSecret("STRIPE_PUBLISHABLE_KEY_TEST");
const stripePublishableKeyLive = defineSecret("STRIPE_PUBLISHABLE_KEY_LIVE");

export const STRIPE_SECRETS = [
  stripeSecretKeyTest,
  stripeSecretKeyLive,
  stripeWebhookSecretTest,
  stripeWebhookSecretLive,
  stripePublishableKeyTest,
  stripePublishableKeyLive,
];

/** API v1 (PaymentIntents, Account Links, webhooks). */
export const STRIPE_API_VERSION = "2025-02-24.acacia" as const;
export type StripeConnectStatus =
  | "not_connected"
  | "pending"
  | "complete"
  | "restricted";
/** Lazy-load SDK Stripe (évite timeout discovery Firebase au deploy). */
export function loadStripeSdk(): typeof import("stripe").default {
  // eslint-disable-next-line @typescript-eslint/no-require-imports
  return require("stripe") as typeof import("stripe").default;
}

/** Sélectionne les secrets Stripe selon la base Firestore (dev = test). */
export function stripeCredentials(): {
  secretKey: string;
  publishableKey: string;
  webhookSecret: string;
} {
  if (isProdDatabase()) {
    return {
      secretKey: stripeSecretKeyLive.value().trim(),
      publishableKey: stripePublishableKeyLive.value().trim(),
      webhookSecret: stripeWebhookSecretLive.value().trim(),
    };
  }
  return {
    secretKey: stripeSecretKeyTest.value().trim(),
    publishableKey: stripePublishableKeyTest.value().trim(),
    webhookSecret: stripeWebhookSecretTest.value().trim(),
  };
}

/** Client Stripe API pour le contexte courant (test ou live). */
export function stripeClient(): Stripe {
  const { secretKey } = stripeCredentials();
  if (!secretKey || !secretKey.startsWith("sk_")) {
    throw new HttpsError(
      "failed-precondition",
      "Clé secrète Stripe non configurée pour cet environnement",
    );
  }
  const StripeCtor = loadStripeSdk();
  return new StripeCtor(secretKey, {
    apiVersion: STRIPE_API_VERSION,
  });
}

/** Transforme une erreur Stripe en HttpsError lisible côté client. */
export function mapStripeCallableError(error: unknown, fallback: string): HttpsError {
  if (error instanceof HttpsError) return error;
  const message =
    error &&
    typeof error === "object" &&
    "message" in error &&
    typeof (error as { message: unknown }).message === "string"
      ? (error as { message: string }).message
      : fallback;
  if (message.includes("signed up for Connect")) {
    return new HttpsError(
      "failed-precondition",
      "Active Stripe Connect sur ton compte plateforme (dashboard.stripe.com/connect), puis réessaie.",
    );
  }
  if (
    message.includes("platform questionnaire") ||
    message.includes("connect_profile_not_submitted")
  ) {
    return new HttpsError(
      "failed-precondition",
      "Complète le questionnaire plateforme Connect dans le Dashboard Stripe, puis réessaie.",
    );
  }
  return new HttpsError("failed-precondition", message.slice(0, 300) || fallback);
}

/** Déduit le statut Connect depuis un Account Stripe. */
export function connectStatusFromAccount(account: Stripe.Account): StripeConnectStatus {
  if (account.charges_enabled && account.details_submitted) {
    return "complete";
  }
  if (account.requirements?.disabled_reason) {
    return "restricted";
  }
  if (account.details_submitted || (account.requirements?.currently_due?.length ?? 0) > 0) {
    return "pending";
  }
  return "pending";
}
