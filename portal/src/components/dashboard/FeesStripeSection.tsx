"use client";

import { BrandMarkSpinner } from "@/components/common/BrandMarkSpinner";
import type { StripeConnectStatus } from "@/lib/firebase/clubService";
import { STRIPE_PAYMENTS_LIVE } from "@/lib/featureFlags";
import { StatusBadge } from "@/components/ui/StatusBadge";
import { stripeStatusLabel, stripeStatusTone } from "./feesConfigFormHelpers";
import panelStyles from "./DashboardPanel.module.css";
import styles from "./FeesConfigForm.module.css";

type FeesStripeSectionProps = {
  stripeConnectStatus: StripeConnectStatus;
  stripeAccountId: string;
  stripeReady: boolean;
  onlinePaymentEnabled: boolean;
  onToggleOnlinePayment: (enabled: boolean) => void;
  /** Connecter / rafraîchir le compte Stripe : droit Administrateur seul. */
  canConnectStripe: boolean;
  connectBusy: boolean;
  stripeOpening: boolean;
  saving: boolean;
  seasonId: string | null;
  onActivateOnlinePayments: () => void;
  onConnectStripe: () => void;
  onRefreshConnectStatus: () => void;
};

/** Section « Stripe » : connexion du compte club et toggle paiement CB. */
export function FeesStripeSection({
  stripeConnectStatus,
  stripeAccountId,
  stripeReady,
  onlinePaymentEnabled,
  onToggleOnlinePayment,
  canConnectStripe,
  connectBusy,
  stripeOpening,
  saving,
  seasonId,
  onActivateOnlinePayments,
  onConnectStripe,
  onRefreshConnectStatus,
}: FeesStripeSectionProps) {
  return (
    <section
      className={`${panelStyles.panel} ${styles.section}`}
      data-tone="orange"
      data-enabled={
        !STRIPE_PAYMENTS_LIVE
          ? "false"
          : onlinePaymentEnabled && stripeReady
            ? "true"
            : "setup"
      }
      aria-labelledby="fees-stripe"
    >
      <div className={styles.sectionTop}>
        <div className={styles.sectionTitleRow}>
          <h2 id="fees-stripe" className={styles.sectionTitle}>
            Stripe
          </h2>
          <span role="status">
            <StatusBadge tone={stripeStatusTone(stripeConnectStatus)}>
              {stripeStatusLabel(stripeConnectStatus)}
            </StatusBadge>
          </span>
        </div>
        <label className={styles.toggle}>
          <span className={styles.toggleLabel}>
            {onlinePaymentEnabled && STRIPE_PAYMENTS_LIVE && stripeReady
              ? "Activé"
              : "Désactivé"}
          </span>
          <input
            type="checkbox"
            role="switch"
            checked={onlinePaymentEnabled}
            onChange={(e) => onToggleOnlinePayment(e.target.checked)}
            disabled={!STRIPE_PAYMENTS_LIVE || !stripeReady}
            aria-label="Activer le paiement en ligne Stripe"
          />
          <span className={styles.toggleTrack} aria-hidden="true" />
        </label>
      </div>
      <div className={styles.sectionBody}>
        {!STRIPE_PAYMENTS_LIVE ? (
          <p className={styles.sectionLead} role="status">
            Paiement CB Stripe — active{" "}
            <code>NEXT_PUBLIC_STRIPE_LIVE=true</code> en local après avoir
            posé les secrets Functions.
          </p>
        ) : canConnectStripe ? (
          <p className={styles.sectionLead}>
            Connecte le compte bancaire du club via Stripe Express, puis
            active le bouton « Payer en ligne » pour les membres.
          </p>
        ) : (
          <p className={styles.sectionLead}>
            Seul un administrateur du club peut connecter ou mettre à jour
            le compte Stripe.
          </p>
        )}
        {stripeAccountId ? (
          <p className={styles.connectAccountId}>
            Compte connecté · {stripeAccountId}
          </p>
        ) : null}
        {STRIPE_PAYMENTS_LIVE &&
        stripeReady &&
        !onlinePaymentEnabled &&
        seasonId ? (
          <button
            type="button"
            className={styles.activateButton}
            disabled={saving || connectBusy}
            onClick={onActivateOnlinePayments}
          >
            {saving ? "Activation…" : "Activer les paiements CB maintenant"}
          </button>
        ) : null}
        {canConnectStripe ? (
        <div className={styles.chips}>
          <button
            type="button"
            className={styles.primaryButton}
            disabled={!STRIPE_PAYMENTS_LIVE || connectBusy}
            aria-busy={stripeOpening || undefined}
            onClick={onConnectStripe}
          >
            {stripeOpening ? (
              <>
                <span aria-hidden="true">
                  <BrandMarkSpinner size={17} tone="onDark" />
                </span>
                Ouverture…
              </>
            ) : stripeReady ? (
              "Mettre à jour Stripe"
            ) : stripeConnectStatus === "pending" ? (
              "Continuer l’onboarding"
            ) : (
              "Connecter Stripe"
            )}
          </button>
          {stripeAccountId ? (
            <button
              type="button"
              className={styles.chip}
              disabled={connectBusy}
              onClick={onRefreshConnectStatus}
            >
              Rafraîchir le statut
            </button>
          ) : null}
        </div>
        ) : null}
      </div>
    </section>
  );
}
