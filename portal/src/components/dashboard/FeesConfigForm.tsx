"use client";

import { FormEvent, useEffect, useMemo, useRef, useState } from "react";
import { useToast } from "@/components/ToastProvider";
import {
  buildSeasonLabelOptions,
  FEE_CURRENCY_OPTIONS,
  FeeCurrency,
  FeePaymentMethod,
  FeesConfig,
  FeeTierDraft,
  tiersDraftToFeeTiers,
} from "@/lib/dashboard/feesConfig";
import { updateClubSeasonEndDate, updateOnlinePaymentConfig } from "@/lib/firebase/clubService";
import { loadTeamsForClub } from "@/lib/firebase/eventService";
import {
  createSeason,
  parseDateInput,
  updateSeason,
  updateSeasonPaymentMethods,
} from "@/lib/firebase/feeService";
import { defaultSeasonEndDate, isSeasonEndAfterMax, maxSeasonEndDate } from "@/lib/planning/seasonEnd";
import { STRIPE_PAYMENTS_LIVE } from "@/lib/featureFlags";
import { FeesSeasonSection } from "./FeesSeasonSection";
import { FeesTierList } from "./FeesTierList";
import { FeesOfflineSection } from "./FeesOfflineSection";
import { FeesStripeSection } from "./FeesStripeSection";
import { FeesCategoryLinkDialog } from "./FeesCategoryLinkDialog";
import { useFeesStripeConnect } from "./useFeesStripeConnect";
import {
  buildFormSnapshot,
  snapshotsEqual,
  toDateInputValue,
} from "./feesConfigFormHelpers";
import styles from "./FeesConfigForm.module.css";

/** Props du formulaire de configuration cotisations. */
type FeesConfigFormProps = {
  initial: FeesConfig;
  clubId: string;
  uid: string;
  /** Connecter / rafraîchir le compte Stripe : droit Administrateur seul. */
  canConnectStripe: boolean;
  onSaved?: () => void;
};

const SEASON_LABEL_OPTIONS = buildSeasonLabelOptions();

/** Formulaire de configuration cotisations (saison + Stripe Connect → Firestore). */
export function FeesConfigForm({
  initial,
  clubId,
  uid,
  canConnectStripe,
  onSaved,
}: FeesConfigFormProps) {
  const { showToast } = useToast();
  const [seasonId, setSeasonId] = useState(initial.seasonId);
  const [seasonLabel, setSeasonLabel] = useState(() =>
    SEASON_LABEL_OPTIONS.includes(initial.seasonLabel)
      ? initial.seasonLabel
      : SEASON_LABEL_OPTIONS[1] ?? SEASON_LABEL_OPTIONS[0],
  );
  const [currency, setCurrency] = useState<FeeCurrency>(() =>
    FEE_CURRENCY_OPTIONS.some((option) => option.id === initial.currency)
      ? (initial.currency as FeeCurrency)
      : "EUR",
  );
  const [paymentDeadline, setPaymentDeadline] = useState(
    initial.paymentDeadline,
  );
  const [seasonEndDate, setSeasonEndDate] = useState(
    initial.seasonEndDate || toDateInputValue(defaultSeasonEndDate()),
  );
  const [paymentInstructions, setPaymentInstructions] = useState(
    initial.paymentInstructions,
  );
  const [iban, setIban] = useState(initial.iban);
  const [paymentMethods, setPaymentMethods] = useState<FeePaymentMethod[]>(
    initial.paymentMethods,
  );
  const [tiers, setTiers] = useState<FeeTierDraft[]>(initial.tiers);
  const [onlinePaymentEnabled, setOnlinePaymentEnabled] = useState(
    initial.onlinePaymentEnabled,
  );
  const [saving, setSaving] = useState(false);
  const savingRef = useRef(false);
  const [sportCategories, setSportCategories] = useState<string[]>([]);
  const [categoryLinkTierId, setCategoryLinkTierId] = useState<string | null>(
    null,
  );
  const [categoryDraft, setCategoryDraft] = useState("");

  const stripe = useFeesStripeConnect({
    clubId,
    initialStatus: initial.stripeConnectStatus,
    initialAccountId: initial.stripeConnectedAccountId,
    canConnectStripe,
  });
  const { stripeReady } = stripe;

  const [savedSnapshot, setSavedSnapshot] = useState(() =>
    buildFormSnapshot({
      seasonLabel: SEASON_LABEL_OPTIONS.includes(initial.seasonLabel)
        ? initial.seasonLabel
        : SEASON_LABEL_OPTIONS[1] ?? SEASON_LABEL_OPTIONS[0] ?? "",
      currency: FEE_CURRENCY_OPTIONS.some((option) => option.id === initial.currency)
        ? (initial.currency as FeeCurrency)
        : "EUR",
      paymentDeadline: initial.paymentDeadline,
      seasonEndDate:
        initial.seasonEndDate || toDateInputValue(defaultSeasonEndDate()),
      paymentInstructions: initial.paymentInstructions,
      iban: initial.iban,
      paymentMethods: initial.paymentMethods,
      tiers: initial.tiers,
      onlinePaymentEnabled: initial.onlinePaymentEnabled,
    }),
  );

  const currentSnapshot = useMemo(
    () =>
      buildFormSnapshot({
        seasonLabel,
        currency,
        paymentDeadline,
        seasonEndDate,
        paymentInstructions,
        iban,
        paymentMethods,
        tiers,
        onlinePaymentEnabled,
      }),
    [
      seasonLabel,
      currency,
      paymentDeadline,
      seasonEndDate,
      paymentInstructions,
      iban,
      paymentMethods,
      tiers,
      onlinePaymentEnabled,
    ],
  );

  const isDirty = !snapshotsEqual(currentSnapshot, savedSnapshot);

  const seasonValid = useMemo(() => {
    if (!seasonLabel.trim()) return false;
    if (!seasonEndDate) return false;
    if (tiers.length === 0) return false;
    if (tiers.some((tier) => !tier.label.trim() || tier.amountCents <= 0)) {
      return false;
    }
    return true;
  }, [seasonLabel, seasonEndDate, tiers]);

  const stripeGateOk = !(
    STRIPE_PAYMENTS_LIVE &&
    onlinePaymentEnabled &&
    !stripeReady
  );

  const onlineConfigDirty =
    onlinePaymentEnabled !== savedSnapshot.onlinePaymentEnabled ||
    JSON.stringify(currentSnapshot.paymentMethods) !==
      JSON.stringify(savedSnapshot.paymentMethods);

  /** Saison déjà créée : on peut sauver le toggle Stripe même si un palier brouillon est invalide. */
  const canSaveOnlineOnly =
    Boolean(seasonId) && onlineConfigDirty && stripeGateOk;

  const canSave =
    isDirty && stripeGateOk && (seasonValid || canSaveOnlineOnly);

  useEffect(() => {
    let cancelled = false;
    void loadTeamsForClub(clubId).then((teams) => {
      if (cancelled) return;
      const categories = [
        ...new Set(
          teams
            .map((team) => team.category.trim())
            .filter((category) => category.length > 0),
        ),
      ].sort((a, b) => a.localeCompare(b, "fr"));
      setSportCategories(categories);
    });
    return () => {
      cancelled = true;
    };
  }, [clubId]);

  function setOnlinePayment(enabled: boolean) {
    setOnlinePaymentEnabled(enabled);
    if (!enabled) {
      setPaymentMethods((current) =>
        current.filter((method) => method !== "carte_bancaire"),
      );
    } else if (!paymentMethods.includes("carte_bancaire")) {
      setPaymentMethods((current) => [...current, "carte_bancaire"]);
    }
  }

  function toggleMethod(method: FeePaymentMethod) {
    setPaymentMethods((current) =>
      current.includes(method)
        ? current.filter((m) => m !== method)
        : [...current, method],
    );
  }

  function updateTier(
    id: string,
    patch: Partial<Pick<FeeTierDraft, "label" | "amountCents" | "category">>,
  ) {
    setTiers((current) =>
      current.map((tier) => (tier.id === id ? { ...tier, ...patch } : tier)),
    );
  }

  function addTier() {
    const id = `tier_${Date.now()}`;
    setTiers((current) => [
      ...current,
      { id, label: "Nouveau palier", amountCents: 0, category: "" },
    ]);
  }

  function removeTier(id: string) {
    setTiers((current) => current.filter((tier) => tier.id !== id));
    if (categoryLinkTierId === id) {
      setCategoryLinkTierId(null);
      setCategoryDraft("");
    }
  }

  function openCategoryLink(tier: FeeTierDraft) {
    setCategoryLinkTierId(tier.id);
    setCategoryDraft(tier.category);
  }

  function closeCategoryLink() {
    setCategoryLinkTierId(null);
    setCategoryDraft("");
  }

  function confirmCategoryLink() {
    if (!categoryLinkTierId) return;
    updateTier(categoryLinkTierId, { category: categoryDraft });
    closeCategoryLink();
  }

  const categoryLinkTier = categoryLinkTierId
    ? tiers.find((tier) => tier.id === categoryLinkTierId) ?? null
    : null;

  async function persistOnlinePayment(enabled: boolean) {
    const methods = enabled
      ? paymentMethods.includes("carte_bancaire")
        ? paymentMethods
        : [...paymentMethods, "carte_bancaire" as FeePaymentMethod]
      : paymentMethods.filter((method) => method !== "carte_bancaire");

    if (seasonId) {
      await updateSeasonPaymentMethods(clubId, seasonId, methods);
    }
    await updateOnlinePaymentConfig({
      clubId,
      enabled: STRIPE_PAYMENTS_LIVE && enabled && stripeReady,
    });

    setPaymentMethods(methods);
    setOnlinePaymentEnabled(enabled);
    setSavedSnapshot(
      buildFormSnapshot({
        seasonLabel,
        currency,
        paymentDeadline,
        seasonEndDate,
        paymentInstructions,
        iban,
        paymentMethods: methods,
        tiers,
        onlinePaymentEnabled: STRIPE_PAYMENTS_LIVE && enabled && stripeReady,
      }),
    );
  }

  async function handleActivateOnlinePayments() {
    if (!stripeReady || !seasonId || stripe.connectBusy || savingRef.current) return;
    savingRef.current = true;
    setSaving(true);
    try {
      await persistOnlinePayment(true);
      showToast("Paiement CB Stripe activé pour les membres", "success");
      onSaved?.();
    } catch (error) {
      showToast(
        error instanceof Error
          ? error.message
          : "Impossible d’activer le paiement CB",
        "error",
      );
    } finally {
      savingRef.current = false;
      setSaving(false);
    }
  }

  async function onSubmit(event: FormEvent) {
    event.preventDefault();
    if (!canSave || savingRef.current) return;
    savingRef.current = true;
    setSaving(true);

    try {
      const enabled =
        STRIPE_PAYMENTS_LIVE && onlinePaymentEnabled && stripeReady;

      if (seasonValid) {
        const seasonPayload = {
          seasonLabel: seasonLabel.trim(),
          currency,
          paymentDeadlineAt: parseDateInput(paymentDeadline),
          paymentInstructions: paymentInstructions.trim(),
          paymentMethods,
          iban,
          tiers: tiersDraftToFeeTiers(tiers),
        };

        if (seasonId) {
          await updateSeason(clubId, seasonId, seasonPayload);
        } else {
          const newId = await createSeason(clubId, {
            ...seasonPayload,
            createdBy: uid,
          });
          setSeasonId(newId);
        }

        await updateOnlinePaymentConfig({ clubId, enabled });

        const parsedSeasonEnd = parseDateInput(seasonEndDate);
        if (parsedSeasonEnd && isSeasonEndAfterMax(parsedSeasonEnd)) {
          showToast(
            `La fin de saison ne peut pas dépasser le ${toDateInputValue(maxSeasonEndDate())} (31 juillet).`,
            "error",
          );
          savingRef.current = false;
          setSaving(false);
          return;
        }
        if (parsedSeasonEnd) {
          await updateClubSeasonEndDate({
            clubId,
            seasonEndDate: parsedSeasonEnd,
          });
        }

        setSavedSnapshot(
          buildFormSnapshot({
            seasonLabel: seasonLabel.trim(),
            currency,
            paymentDeadline,
            seasonEndDate,
            paymentInstructions: paymentInstructions.trim(),
            iban,
            paymentMethods,
            tiers,
            onlinePaymentEnabled: enabled,
          }),
        );
      } else if (canSaveOnlineOnly) {
        await persistOnlinePayment(onlinePaymentEnabled);
      } else {
        showToast(
          "Complète les paliers (montant > 0) avant d’enregistrer.",
          "error",
        );
        savingRef.current = false;
        setSaving(false);
        return;
      }

      showToast("Enregistré dans Firestore", "success");
      onSaved?.();
    } catch (error) {
      showToast(
        error instanceof Error
          ? error.message
          : "Échec de l’enregistrement.",
        "error",
      );
    } finally {
      savingRef.current = false;
      setSaving(false);
    }
  }

  return (
    <form className={styles.form} onSubmit={(e) => void onSubmit(e)}>
      {!seasonId ? (
        <p className={styles.sectionLead} role="status">
          Aucune saison active — enregistrez pour en créer une.
        </p>
      ) : null}

      <FeesSeasonSection
        seasonLabel={seasonLabel}
        onSeasonLabelChange={setSeasonLabel}
        seasonLabelOptions={SEASON_LABEL_OPTIONS}
        currency={currency}
        onCurrencyChange={setCurrency}
        seasonEndDate={seasonEndDate}
        onSeasonEndDateChange={setSeasonEndDate}
        paymentDeadline={paymentDeadline}
        onPaymentDeadlineChange={setPaymentDeadline}
      />

      <FeesTierList
        tiers={tiers}
        onUpdateTier={updateTier}
        onAddTier={addTier}
        onRemoveTier={removeTier}
        onOpenCategoryLink={openCategoryLink}
      />

      <FeesOfflineSection
        paymentInstructions={paymentInstructions}
        onPaymentInstructionsChange={setPaymentInstructions}
        iban={iban}
        onIbanChange={setIban}
        paymentMethods={paymentMethods}
        onlinePaymentEnabled={onlinePaymentEnabled}
        onToggleMethod={toggleMethod}
      />

      <FeesStripeSection
        stripeConnectStatus={stripe.stripeConnectStatus}
        stripeAccountId={stripe.stripeAccountId}
        stripeReady={stripeReady}
        onlinePaymentEnabled={onlinePaymentEnabled}
        onToggleOnlinePayment={setOnlinePayment}
        canConnectStripe={canConnectStripe}
        connectBusy={stripe.connectBusy}
        stripeOpening={stripe.stripeOpening}
        saving={saving}
        seasonId={seasonId}
        onActivateOnlinePayments={() => void handleActivateOnlinePayments()}
        onConnectStripe={() => void stripe.handleConnectStripe()}
        onRefreshConnectStatus={() => void stripe.handleRefreshConnectStatus()}
      />

      <div className={styles.footer}>
        <button
          type="submit"
          className={styles.primaryButton}
          data-ready={canSave ? "true" : undefined}
          disabled={!canSave || saving}
        >
          {saving ? "Enregistrement…" : "Enregistrer"}
        </button>
        {canSave ? (
          <span className={styles.unsavedHint} role="status">
            Modifications non enregistrées
          </span>
        ) : isDirty && !seasonValid && !canSaveOnlineOnly ? (
          <span className={styles.unsavedHint} role="status">
            Un palier est incomplet (montant &gt; 0 requis)
          </span>
        ) : null}
      </div>

      {categoryLinkTier ? (
        <FeesCategoryLinkDialog
          tierLabel={categoryLinkTier.label}
          sportCategories={sportCategories}
          categoryDraft={categoryDraft}
          onCategoryDraftChange={setCategoryDraft}
          onClose={closeCategoryLink}
          onConfirm={confirmCategoryLink}
        />
      ) : null}
    </form>
  );
}
