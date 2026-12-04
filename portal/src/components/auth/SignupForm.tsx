"use client";

import Link from "next/link";
import { FormEvent, Suspense, useEffect, useState } from "react";
import { useSearchParams } from "next/navigation";
import { AuthDivider, GoogleSignInButton } from "@/components/auth/GoogleSignInButton";
import { PasswordRequirements } from "@/components/auth/PasswordRequirements";
import { BrandMarkSpinner } from "@/components/common/BrandMarkSpinner";
import { InlineLogoLoader } from "@/components/common/ViroLogoLoader";
import { handleGoogleAuthError } from "@/lib/auth/handleGoogleAuthError";
import { captureFounderIntentFromSearch } from "@/lib/auth/signupIntent";
import { validateEmail } from "@/lib/auth/validateEmail";
import { validatePassword } from "@/lib/auth/passwordPolicy";
import {
  firstNameError,
  lastNameError,
} from "@/lib/format/personDataFormat";
import { useAuth } from "@/lib/firebase/AuthProvider";
import { usePendingOverlay } from "@/lib/ui/usePendingOverlay";
import styles from "./AuthForm.module.css";

/** Filet de sécurité si la redirection post-auth ne vient jamais. */
const AUTH_PENDING_TIMEOUT_MS = 20_000;

type FieldErrors = {
  firstName?: string;
  lastName?: string;
  email?: string;
  password?: string;
  confirmPassword?: string;
  form?: string;
};

type SignupFormProps = {
  /**
   * Marque le parcours « après inscription » dès le démarrage de la tentative
   * (avant `signedIn`), pour que la redirect ne dépende pas de la carte visible.
   */
  onSignupAttemptChange?: (active: boolean) => void;
  /** Indique au carrousel qu’une auth est en cours (verrouille la navigation). */
  onBusyChange?: (busy: boolean) => void;
};

/**
 * Formulaire d’inscription Firebase Auth + profil users/{uid}. La redirection
 * post-auth est portée par la page (`AuthCarousel`).
 */
export function SignupForm({
  onSignupAttemptChange,
  onBusyChange,
}: SignupFormProps = {}) {
  return (
    <Suspense fallback={<InlineLogoLoader size={40} />}>
      <SignupFormContent
        onSignupAttemptChange={onSignupAttemptChange}
        onBusyChange={onBusyChange}
      />
    </Suspense>
  );
}

function SignupFormContent({
  onSignupAttemptChange,
  onBusyChange,
}: SignupFormProps) {
  const searchParams = useSearchParams();
  const { signUp, signInWithGoogle } = useAuth();
  const [firstName, setFirstName] = useState("");
  const [lastName, setLastName] = useState("");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [showPassword, setShowPassword] = useState(false);
  const [confirmPassword, setConfirmPassword] = useState("");
  const [errors, setErrors] = useState<FieldErrors>({});
  const [submitting, setSubmitting] = useState(false);
  const [googleLoading, setGoogleLoading] = useState(false);
  const pendingOverlay = usePendingOverlay("Inscription…", {
    timeoutMs: AUTH_PENDING_TIMEOUT_MS,
    onTimeout: () => {
      setSubmitting(false);
      setGoogleLoading(false);
      onSignupAttemptChange?.(false);
    },
  });

  useEffect(() => {
    captureFounderIntentFromSearch(searchParams.toString());
  }, [searchParams]);

  const isBusy = submitting || googleLoading || pendingOverlay.pending;

  useEffect(() => {
    onBusyChange?.(isBusy);
    return () => onBusyChange?.(false);
  }, [isBusy, onBusyChange]);

  function validate(): FieldErrors {
    const nextErrors: FieldErrors = {};
    const firstError = firstNameError(firstName);
    if (firstError) nextErrors.firstName = firstError;
    const lastError = lastNameError(lastName);
    if (lastError) nextErrors.lastName = lastError;
    const emailError = validateEmail(email);
    if (emailError) nextErrors.email = emailError;
    const passwordError = validatePassword(password);
    if (passwordError) nextErrors.password = passwordError;
    if (!confirmPassword) {
      nextErrors.confirmPassword = "Confirme ton mot de passe.";
    } else if (confirmPassword !== password) {
      nextErrors.confirmPassword = "Les mots de passe ne correspondent pas.";
    }
    return nextErrors;
  }

  async function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const nextErrors = validate();
    setErrors(nextErrors);
    if (Object.keys(nextErrors).length > 0) return;

    onSignupAttemptChange?.(true);
    setSubmitting(true);
    pendingOverlay.start("Inscription…");
    try {
      await signUp({ email, password, firstName, lastName });
      // Loader conservé jusqu’à la redirection post-auth.
    } catch (error) {
      onSignupAttemptChange?.(false);
      setErrors({
        form:
          error instanceof Error
            ? error.message
            : "Inscription impossible.",
      });
      setSubmitting(false);
      pendingOverlay.fail();
    }
  }

  async function handleGoogleSignUp() {
    setErrors({});
    onSignupAttemptChange?.(true);
    setGoogleLoading(true);
    pendingOverlay.start("Inscription…");
    try {
      await signInWithGoogle({ createProfileIfMissing: true });
      // Loader conservé jusqu’à la redirection post-auth.
    } catch (error) {
      onSignupAttemptChange?.(false);
      const result = handleGoogleAuthError(error, "Inscription Google impossible.");
      if (result.emailToPrefill) setEmail(result.emailToPrefill);
      if (result.formMessage) setErrors({ form: result.formMessage });
      if (result.shouldStopLoading) {
        setGoogleLoading(false);
        pendingOverlay.fail();
      }
    }
  }

  return (
    <>
      {pendingOverlay.overlay}
      <form
        className={`${styles.form} ${styles.formCompact}`}
        onSubmit={handleSubmit}
        noValidate
        aria-busy={isBusy || undefined}
      >
        <div className={styles.fieldRow}>
          <div className={styles.field}>
            <label className={styles.label} htmlFor="signup-first-name">
              Prénom
            </label>
            <input
              id="signup-first-name"
              className={`${styles.input}${errors.firstName ? ` ${styles.inputInvalid}` : ""}`}
              type="text"
              name="firstName"
              autoComplete="given-name"
              placeholder="Tristan"
              value={firstName}
              onChange={(event) => setFirstName(event.target.value)}
              aria-invalid={Boolean(errors.firstName)}
              aria-describedby={
                errors.firstName ? "signup-first-name-error" : undefined
              }
            />
            {errors.firstName ? (
              <p id="signup-first-name-error" className={styles.error} role="alert">
                {errors.firstName}
              </p>
            ) : null}
          </div>

          <div className={styles.field}>
            <label className={styles.label} htmlFor="signup-last-name">
              Nom
            </label>
            <input
              id="signup-last-name"
              className={`${styles.input}${errors.lastName ? ` ${styles.inputInvalid}` : ""}`}
              type="text"
              name="lastName"
              autoComplete="family-name"
              placeholder="Heraud"
              value={lastName}
              onChange={(event) => setLastName(event.target.value)}
              aria-invalid={Boolean(errors.lastName)}
              aria-describedby={
                errors.lastName ? "signup-last-name-error" : undefined
              }
            />
            {errors.lastName ? (
              <p id="signup-last-name-error" className={styles.error} role="alert">
                {errors.lastName}
              </p>
            ) : null}
          </div>
        </div>

        <div className={styles.field}>
          <label className={styles.label} htmlFor="signup-email">
            E-mail
          </label>
          <input
            id="signup-email"
            className={`${styles.input}${errors.email ? ` ${styles.inputInvalid}` : ""}`}
            type="email"
            name="email"
            autoComplete="email"
            placeholder="toi@club.fr"
            value={email}
            onChange={(event) => setEmail(event.target.value)}
            aria-invalid={Boolean(errors.email)}
            aria-describedby={errors.email ? "signup-email-error" : undefined}
          />
          {errors.email ? (
            <p id="signup-email-error" className={styles.error} role="alert">
              {errors.email}
            </p>
          ) : null}
        </div>

        <div className={styles.fieldRow}>
          <div className={styles.field}>
            <label className={styles.label} htmlFor="signup-password">
              Mot de passe
            </label>
            <div className={styles.passwordField}>
              <input
                id="signup-password"
                className={`${styles.input}${errors.password ? ` ${styles.inputInvalid}` : ""}`}
                type={showPassword ? "text" : "password"}
                name="password"
                autoComplete="new-password"
                placeholder="••••••••"
                value={password}
                onChange={(event) => setPassword(event.target.value)}
                aria-invalid={Boolean(errors.password)}
                aria-describedby={
                  errors.password
                    ? "signup-password-requirements signup-password-error"
                    : "signup-password-requirements"
                }
              />
              <button
                type="button"
                className={styles.passwordToggle}
                onClick={() => setShowPassword((visible) => !visible)}
                aria-label={
                  showPassword
                    ? "Masquer le mot de passe"
                    : "Afficher le mot de passe"
                }
              >
                {showPassword ? (
                  <svg xmlns="http://www.w3.org/2000/svg" width="20" height="20" viewBox="0 0 256 256" fill="currentColor" aria-hidden="true">
                    <path d="M53.92,34.62A8,8,0,1,0,42.08,45.38L61.32,66.55C25,88.84,9.38,123.2,8.69,124.76a8,8,0,0,0,0,6.5c.35.79,8.82,19.57,27.65,38.14C55.46,186.53,83.34,200,112,200a117.55,117.55,0,0,0,32.9-4.73l30.17,33.17a8,8,0,1,0,11.84-10.76ZM128,184c-22.09,0-42.15-9.15-58.25-26.08a133.16,133.16,0,0,1-18.22-24.47L76.69,152A32,32,0,0,0,128,184Z" />
                  </svg>
                ) : (
                  <svg xmlns="http://www.w3.org/2000/svg" width="20" height="20" viewBox="0 0 256 256" fill="currentColor" aria-hidden="true">
                    <path d="M247.31,124.76c-.35-.79-8.82-19.58-27.65-38.14C202.57,57.67,174.69,44,144,44S85.43,57.67,66.34,86.62C47.51,105.18,39,124,38.69,124.76a8,8,0,0,0,0,6.5c.35.79,8.82,19.57,27.65,38.14C85.43,198.33,113.31,212,144,212s58.57-13.67,77.66-42.62c18.83-18.57,27.3-37.35,27.65-38.14A8,8,0,0,0,247.31,124.76ZM144,196c-22.09,0-42.15-9.15-58.25-26.08a133.16,133.16,0,0,1-18.22-24.47A133.16,133.16,0,0,1,85.75,121.08C101.85,104.15,121.91,95,144,95s42.15,9.15,58.25,26.08a133.16,133.16,0,0,1,18.22,24.47A133.16,133.16,0,0,1,202.25,169.92C186.15,186.85,166.09,196,144,196Zm0-84a32,32,0,1,0,32,32A32,32,0,0,0,144,112Zm0,48a16,16,0,1,1,16-16A16,16,0,0,1,144,160Z" />
                  </svg>
                )}
              </button>
            </div>
            {errors.password ? (
              <p id="signup-password-error" className={styles.error} role="alert">
                {errors.password}
              </p>
            ) : null}
          </div>

          <div className={styles.field}>
            <label className={styles.label} htmlFor="signup-confirm">
              Confirmer le mot de passe
            </label>
            <input
              id="signup-confirm"
              className={`${styles.input}${errors.confirmPassword ? ` ${styles.inputInvalid}` : ""}`}
              type="password"
              name="confirmPassword"
              autoComplete="new-password"
              placeholder="••••••••"
              value={confirmPassword}
              onChange={(event) => setConfirmPassword(event.target.value)}
              onPaste={(event) => event.preventDefault()}
              aria-invalid={Boolean(errors.confirmPassword)}
              aria-describedby={
                errors.confirmPassword ? "signup-confirm-error" : undefined
              }
            />
            {errors.confirmPassword ? (
              <p id="signup-confirm-error" className={styles.error} role="alert">
                {errors.confirmPassword}
              </p>
            ) : null}
          </div>
        </div>

        <PasswordRequirements
          password={password}
          id="signup-password-requirements"
        />

        <p className={styles.termsMention}>
          En créant ton compte, tu acceptes les{" "}
          <Link href="/legal/cgu" className={styles.inlineLink}>
            CGU
          </Link>{" "}
          et la{" "}
          <Link href="/legal/privacy" className={styles.inlineLink}>
            politique de confidentialité
          </Link>
          .
        </p>

        {errors.form ? (
          <p className={styles.error} role="alert">
            {errors.form}
          </p>
        ) : null}

        <button className={styles.submit} type="submit" disabled={isBusy}>
          {submitting ? (
            <>
              <span aria-hidden="true">
                <BrandMarkSpinner size={17} tone="onDark" />
              </span>
              Création…
            </>
          ) : (
            "Créer mon compte"
          )}
        </button>
      </form>

      <AuthDivider />

      <GoogleSignInButton
        onClick={handleGoogleSignUp}
        loading={googleLoading}
        disabled={submitting || pendingOverlay.pending}
      />
    </>
  );
}
