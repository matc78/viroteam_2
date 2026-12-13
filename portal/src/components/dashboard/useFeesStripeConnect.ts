"use client";

import { useEffect, useState } from "react";
import { usePathname, useRouter, useSearchParams } from "next/navigation";
import * as Sentry from "@sentry/nextjs";
import { useToast } from "@/components/ToastProvider";
import type { StripeConnectStatus } from "@/lib/firebase/clubService";
import { getStripeConnectStatus } from "@/lib/firebase/callableService";
import {
  createStripeConnectLink,
} from "@/lib/firebase/callableService";
import {
  FeePaymentAnalytics,
  feePaymentErrorCode,
} from "@/lib/fees/feePaymentAnalytics";
import { isPortalRoutePath } from "@/lib/dashboard/portalRoute";

/** Timeout d'ouverture Stripe Connect (callable + cold start). */
const STRIPE_CONNECT_OPEN_TIMEOUT_MS = 45_000;

type UseFeesStripeConnectParams = {
  clubId: string;
  /** Statut Connect initial (chargé côté serveur). */
  initialStatus: StripeConnectStatus;
  /** Id de compte connecté initial. */
  initialAccountId: string;
  /** Connecter / rafraîchir le compte Stripe : droit Administrateur seul. */
  canConnectStripe: boolean;
};

/**
 * État et actions Stripe Connect du formulaire cotisations : ouverture
 * de l'onboarding, rafraîchissement du statut et traitement du retour
 * `?stripe=return|refresh`.
 */
export function useFeesStripeConnect({
  clubId,
  initialStatus,
  initialAccountId,
  canConnectStripe,
}: UseFeesStripeConnectParams) {
  const { showToast } = useToast();
  const searchParams = useSearchParams();
  const pathname = usePathname();
  const router = useRouter();
  const [stripeConnectStatus, setStripeConnectStatus] =
    useState<StripeConnectStatus>(initialStatus);
  const [stripeAccountId, setStripeAccountId] = useState(initialAccountId);
  const [stripeOpening, setStripeOpening] = useState(false);
  const [statusBusy, setStatusBusy] = useState(false);
  const connectBusy = stripeOpening || statusBusy;
  const stripeReady = stripeConnectStatus === "complete";

  useEffect(() => {
    // Keep-alive : ne traiter `?stripe=` (ni forcer `/fees`) hors Cotisations.
    if (!isPortalRoutePath(pathname, "/fees")) return;
    const stripeParam = searchParams.get("stripe");
    if (stripeParam !== "return" && stripeParam !== "refresh") return;
    if (!canConnectStripe) return;
    let cancelled = false;
    void (async () => {
      try {
        const status = await getStripeConnectStatus({ clubId });
        if (cancelled) return;
        setStripeConnectStatus(status.status as StripeConnectStatus);
        setStripeAccountId(status.accountId ?? "");
        if (status.status === "complete") {
          showToast(
            "Compte Stripe prêt — active le toggle puis Enregistrer",
            "success",
          );
        } else if (stripeParam === "refresh") {
          showToast("Onboarding Stripe à reprendre", "error");
        }
      } catch {
        if (!cancelled) {
          showToast("Impossible de rafraîchir le statut Stripe", "error");
        }
      } finally {
        if (!cancelled) {
          router.replace("/fees");
        }
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [pathname, clubId, canConnectStripe, searchParams, showToast, router]);

  async function handleConnectStripe() {
    if (connectBusy) return;
    setStripeOpening(true);
    let redirected = false;
    let timeoutId = 0;
    FeePaymentAnalytics.trackConnectStarted();
    try {
      const origin = window.location.origin;
      const result = await Promise.race([
        createStripeConnectLink({
          clubId,
          returnUrl: `${origin}/fees?stripe=return`,
          refreshUrl: `${origin}/fees?stripe=refresh`,
        }),
        new Promise<never>((_, reject) => {
          timeoutId = window.setTimeout(() => {
            reject(
              new Error(
                "Délai dépassé — Stripe ne répond pas, réessaie dans un instant",
              ),
            );
          }, STRIPE_CONNECT_OPEN_TIMEOUT_MS);
        }),
      ]);
      if (result.url) {
        redirected = true;
        window.location.assign(result.url);
        return;
      }
      FeePaymentAnalytics.trackConnectFailed("missing_url");
      showToast("Lien Stripe indisponible", "error");
    } catch (err: unknown) {
      FeePaymentAnalytics.trackConnectFailed(feePaymentErrorCode(err));
      Sentry.captureException(err, {
        tags: { feature: "fees", area: "stripe_connect" },
      });
      showToast(
        err instanceof Error
          ? err.message
          : "Impossible de lancer Stripe Connect",
        "error",
      );
    } finally {
      window.clearTimeout(timeoutId);
      // Garder le loader jusqu'au changement de page (succès).
      if (!redirected) setStripeOpening(false);
    }
  }

  async function handleRefreshConnectStatus() {
    if (connectBusy) return;
    setStatusBusy(true);
    try {
      const status = await getStripeConnectStatus({ clubId });
      setStripeConnectStatus(status.status as StripeConnectStatus);
      setStripeAccountId(status.accountId ?? "");
      showToast(
        status.status === "complete"
          ? "Compte Stripe prêt"
          : "Statut Stripe mis à jour",
        "success",
      );
    } catch (err: unknown) {
      FeePaymentAnalytics.trackConnectFailed(feePaymentErrorCode(err));
      Sentry.captureException(err, {
        tags: { feature: "fees", area: "stripe_connect_status" },
      });
      showToast(
        err instanceof Error
          ? err.message
          : "Rafraîchissement Stripe échoué",
        "error",
      );
    } finally {
      setStatusBusy(false);
    }
  }

  return {
    stripeConnectStatus,
    stripeAccountId,
    stripeReady,
    connectBusy,
    stripeOpening,
    handleConnectStripe,
    handleRefreshConnectStatus,
  };
}
