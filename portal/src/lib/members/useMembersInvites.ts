"use client";

import { useToast } from "@/components/ToastProvider";
import type { ClubRecord } from "@/lib/firebase/clubService";
import { sendMemberInvites } from "@/lib/firebase/callableService";
import { buildInviteMessage } from "@/lib/firebase/memberService";
import {
  isMemberInviteEmailEligible,
  type MembersPageData,
} from "@/lib/members/membersView";
import type { RunMemberAction } from "@/lib/members/useMembersActionState";

/**
 * Invitations membres : copie du message d’invitation, envoi e-mail
 * unitaire et envoi groupé par lots (100 membres max par appel callable).
 */
export function useMembersInvites({
  activeClub,
  data,
  setBusy,
  reload,
  runMemberAction,
}: {
  activeClub: ClubRecord | null;
  data: MembersPageData | null;
  setBusy: (busy: boolean) => void;
  reload: () => void;
  runMemberAction: RunMemberAction;
}) {
  const { showToast } = useToast();

  async function copyInviteMessage(params: {
    clubName: string;
    code: string;
  }) {
    const message = buildInviteMessage(params);
    try {
      await navigator.clipboard.writeText(message);
      showToast("Message d’invitation copié.", "success");
    } catch {
      showToast("Impossible de copier dans le presse-papiers.", "error");
    }
  }

  async function emailInvite(params: {
    memberId: string;
  }): Promise<boolean> {
    if (!activeClub) return false;
    return runMemberAction(
      async () => {
        const result = await sendMemberInvites({
          clubId: activeClub.id,
          memberIds: [params.memberId],
        });
        if (result.sent > 0) {
          return;
        }
        const first = result.results[0];
        throw new Error(
          first?.reason ?? "Impossible d’envoyer l’invitation.",
        );
      },
      {
        errorFallback: "Envoi de l’invitation impossible.",
        surfaceErrorInPanel: false,
      },
    );
  }

  async function handleSendInvitesForIds(memberIds: string[]) {
    if (!activeClub || !data) return;
    const uniqueIds = [...new Set(memberIds.filter(Boolean))];
    const membersById = new Map(
      data.members.map((member) => [member.memberId, member]),
    );
    // Garde-fou : uniquement non liés avec e-mail (évite comptes liés / sans mail).
    const eligibleIds = uniqueIds.filter((memberId) => {
      const member = membersById.get(memberId);
      return member ? isMemberInviteEmailEligible(member) : false;
    });
    if (eligibleIds.length === 0) {
      showToast("Aucun membre éligible à une invitation e-mail.", "error");
      return;
    }

    setBusy(true);
    try {
      let sent = 0;
      let skipped = 0;
      let failed = 0;
      const chunkSize = 100;
      for (let offset = 0; offset < eligibleIds.length; offset += chunkSize) {
        const chunk = eligibleIds.slice(offset, offset + chunkSize);
        const result = await sendMemberInvites({
          clubId: activeClub.id,
          memberIds: chunk,
        });
        sent += result.sent;
        skipped += result.skipped;
        failed += result.failed;
      }
      showToast(
        `Invitations : ${sent} envoyée${sent > 1 ? "s" : ""}${
          skipped || failed
            ? ` · ${skipped} ignorée${skipped > 1 ? "s" : ""} · ${failed} échec${failed > 1 ? "s" : ""}`
            : ""
        }.`,
        failed > 0 ? "error" : "success",
      );
      reload();
    } catch (err: unknown) {
      showToast(
        err instanceof Error ? err.message : "Envoi groupé impossible.",
        "error",
      );
    } finally {
      setBusy(false);
    }
  }

  return {
    copyInviteMessage,
    emailInvite,
    handleSendInvitesForIds,
  };
}
