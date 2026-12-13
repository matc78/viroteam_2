"use client";

import { FormEvent, useEffect, useState } from "react";
import { validateEmail } from "@/lib/auth/validateEmail";
import {
  firstNameError,
  lastNameError,
} from "@/lib/format/personDataFormat";
import type { MemberRow } from "@/lib/members/membersView";

/**
 * Édition inline de l'identité (prénom / nom) et de l'e-mail d'une fiche
 * membre en attente d'activation. Les droits ne sont pas modifiables ici.
 */
export function useMemberProfileEdit({
  member,
  busy,
  guardianBusy,
  canEditMember,
  canSeeContact,
  onSaveProfile,
}: {
  member: MemberRow;
  busy: boolean;
  guardianBusy: boolean;
  canEditMember: boolean;
  canSeeContact: boolean;
  onSaveProfile: (input: {
    firstName: string;
    lastName: string;
    email: string;
  }) => Promise<void>;
}) {
  const [firstName, setFirstName] = useState(member.firstName);
  const [lastName, setLastName] = useState(member.lastName);
  const [email, setEmail] = useState(member.email ?? "");
  const [profileError, setProfileError] = useState<string | null>(null);
  const [editingName, setEditingName] = useState(false);
  const [editingEmail, setEditingEmail] = useState(false);

  useEffect(() => {
    setFirstName(member.firstName);
    setLastName(member.lastName);
    setEmail(member.email ?? "");
    setProfileError(null);
    setEditingName(false);
    setEditingEmail(false);
  }, [
    member.memberId,
    member.firstName,
    member.lastName,
    member.email,
    member.license,
  ]);

  function startEditingName() {
    if (busy || guardianBusy || member.hasLinkedAccount || !canEditMember) return;
    setEmail(member.email ?? "");
    setProfileError(null);
    setEditingEmail(false);
    setEditingName(true);
  }

  function cancelEditingName() {
    if (busy || guardianBusy) return;
    setFirstName(member.firstName);
    setLastName(member.lastName);
    setProfileError(null);
    setEditingName(false);
  }

  function startEditingEmail() {
    if (
      busy ||
      guardianBusy ||
      member.hasLinkedAccount ||
      !canEditMember ||
      !canSeeContact
    ) {
      return;
    }
    setFirstName(member.firstName);
    setLastName(member.lastName);
    setEmail(member.email ?? "");
    setProfileError(null);
    setEditingName(false);
    setEditingEmail(true);
  }

  function cancelEditingEmail() {
    if (busy || guardianBusy) return;
    setEmail(member.email ?? "");
    setProfileError(null);
    setEditingEmail(false);
  }

  async function handleNameSubmit(event: FormEvent) {
    event.preventDefault();
    const firstError = firstNameError(firstName);
    const lastError = lastNameError(lastName);
    if (firstError || lastError) {
      setProfileError(firstError ?? lastError ?? "Identité invalide.");
      return;
    }
    if (
      firstName.trim() === member.firstName.trim() &&
      lastName.trim() === member.lastName.trim()
    ) {
      setEditingName(false);
      return;
    }
    setProfileError(null);
    await onSaveProfile({
      firstName,
      lastName,
      email: (member.email ?? "").trim(),
    });
    setEditingName(false);
  }

  async function handleEmailSubmit(event: FormEvent) {
    event.preventDefault();
    // E-mail obligatoire : l’invitation ne peut être acceptée que par cette adresse.
    const trimmedEmail = email.trim().toLowerCase();
    const emailError = validateEmail(trimmedEmail);
    if (emailError) {
      setProfileError(emailError);
      return;
    }
    if (trimmedEmail === (member.email ?? "").trim().toLowerCase()) {
      setEditingEmail(false);
      return;
    }
    setProfileError(null);
    await onSaveProfile({
      firstName: member.firstName,
      lastName: member.lastName,
      email: trimmedEmail,
    });
    setEditingEmail(false);
  }

  return {
    firstName,
    setFirstName,
    lastName,
    setLastName,
    email,
    setEmail,
    profileError,
    setProfileError,
    editingName,
    editingEmail,
    startEditingName,
    cancelEditingName,
    startEditingEmail,
    cancelEditingEmail,
    handleNameSubmit,
    handleEmailSubmit,
  };
}
