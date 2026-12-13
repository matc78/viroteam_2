/**
 * Client HelloAsso : paramètres (secrets), cache du jeton OAuth et petits
 * utilitaires partagés par le checkout et le webhook.
 */
import * as admin from "firebase-admin";
import * as crypto from "crypto";
import { HttpsError } from "firebase-functions/v2/https";
import { defineSecret, defineString } from "firebase-functions/params";
import { db } from "../db";

export const helloAssoClientId = defineSecret("HELLOASSO_CLIENT_ID");
export const helloAssoClientSecret = defineSecret("HELLOASSO_CLIENT_SECRET");
/** Jeton partagé exigé sur le webhook ; vide/non défini ⇒ webhook désactivé (503). */
export const helloAssoWebhookToken = defineSecret("HELLOASSO_WEBHOOK_TOKEN");
export const helloAssoApiBase = defineString("HELLOASSO_API_BASE", {
  default: "https://api.helloasso.com",
});

export type AidInput = {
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

/** Jeton du webhook : query `token` ou header `x-webhook-token`. */
export function webhookTokenFromRequest(req: {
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
export function safeEqual(a: string, b: string): boolean {
  const bufA = Buffer.from(a, "utf8");
  const bufB = Buffer.from(b, "utf8");
  if (bufA.length !== bufB.length) return false;
  return crypto.timingSafeEqual(bufA, bufB);
}

/** Construit initialAmount + terms pour 1× ou 3× (contraintes HelloAsso). */
export function buildInstallmentPlan(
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

export async function getHelloAssoAccessToken(): Promise<string> {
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
