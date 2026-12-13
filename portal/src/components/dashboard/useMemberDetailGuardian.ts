"use client";

import { FormEvent, useEffect, useState } from "react";
import { validateEmail } from "@/lib/auth/validateEmail";
import {
  getMemberGuardian,
  inviteMemberGuardian,
  revokeMemberGuardian,
  type MemberGuardianView,
} from "@/lib/firebase/guardianService";

/**
 * Parent rattaché à une fiche membre : chargement, invitation par e-mail
 * et révocation (un seul parent par enfant).
 */
export function useMemberDetailGuardian({
  clubId,
  memberId,
  canManageParents,
  onParentsChanged,
}: {
  clubId: string;
  memberId: string;
  canManageParents: boolean;
  onParentsChanged?: () => void;
}) {
  const [guardian, setGuardian] = useState<MemberGuardianView | null>(null);
  const [guardianEmail, setGuardianEmail] = useState("");
  const [guardianBusy, setGuardianBusy] = useState(false);
  const [guardianError, setGuardianError] = useState<string | null>(null);

  useEffect(() => {
    setGuardianEmail("");
    setGuardianError(null);
  }, [memberId]);

  useEffect(() => {
    if (!canManageParents) {
      setGuardian(null);
      return;
    }
    let cancelled = false;
    void getMemberGuardian(clubId, memberId)
      .then((view) => {
        if (!cancelled) setGuardian(view);
      })
      .catch(() => {
        if (!cancelled) setGuardian(null);
      });
    return () => {
      cancelled = true;
    };
  }, [clubId, memberId, canManageParents]);

  async function reloadGuardian() {
    const view = await getMemberGuardian(clubId, memberId);
    setGuardian(view);
  }

  async function handleInviteParent(event: FormEvent) {
    event.preventDefault();
    const emailError = validateEmail(guardianEmail);
    if (emailError) {
      setGuardianError(emailError);
      return;
    }
    setGuardianBusy(true);
    setGuardianError(null);
    try {
      await inviteMemberGuardian({
        clubId,
        memberId,
        email: guardianEmail.trim(),
      });
      setGuardianEmail("");
      await reloadGuardian();
      onParentsChanged?.();
    } catch (err: unknown) {
      setGuardianError(
        err instanceof Error ? err.message : "Invitation parent impossible.",
      );
    } finally {
      setGuardianBusy(false);
    }
  }

  async function handleRevokeParent() {
    setGuardianBusy(true);
    setGuardianError(null);
    try {
      await revokeMemberGuardian({
        clubId,
        memberId,
        parentUid: guardian?.parentUid,
      });
      await reloadGuardian();
      onParentsChanged?.();
    } catch (err: unknown) {
      setGuardianError(
        err instanceof Error ? err.message : "Révocation impossible.",
      );
    } finally {
      setGuardianBusy(false);
    }
  }

  return {
    guardian,
    guardianEmail,
    setGuardianEmail,
    guardianBusy,
    guardianError,
    handleInviteParent,
    handleRevokeParent,
  };
}
