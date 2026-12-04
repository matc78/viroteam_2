"use client";

import { useEffect, useMemo, useState } from "react";
import { InlineLogoLoader } from "@/components/common/ViroLogoLoader";
import { useChat } from "@/lib/chat/ChatProvider";
import { useAuth } from "@/lib/firebase/AuthProvider";
import { createCoachDm } from "@/lib/firebase/chatService";
import { loadTeamsForClub } from "@/lib/firebase/eventService";
import { listClubMembers } from "@/lib/firebase/memberService";
import { primaryBadge, type MemberBadge } from "@/lib/auth/permissions";
import { badgeLabel } from "@/lib/copy/badgeCopy";
import { rosterContains } from "@/lib/teams/viewerTeamScope";
import { useDialogA11y } from "@/lib/ui/useDialogA11y";
import styles from "./ComposeConversationDialog.module.css";
import { chatCopy } from "@/lib/copy/chatCopy";

type TargetOption = {
  uid: string;
  label: string;
  badge: MemberBadge;
};

/**
 * Dialog nouvelle discussion : sélection club + coaches/admins autorisés,
 * puis callable `createCoachDm`.
 */
export function ComposeConversationDialog() {
  const { user, bureauClubs, familyClubs, profile } = useAuth();
  const { closeCompose, openThread } = useChat();
  const clubs = useMemo(() => {
    const map = new Map<string, { id: string; name: string }>();
    for (const club of [...bureauClubs, ...familyClubs]) {
      map.set(club.id, { id: club.id, name: club.name });
    }
    return [...map.values()];
  }, [bureauClubs, familyClubs]);

  const [clubId, setClubId] = useState(clubs[0]?.id ?? "");
  const [targets, setTargets] = useState<TargetOption[]>([]);
  const [selected, setSelected] = useState<Set<string>>(new Set());
  const [loading, setLoading] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (!clubId && clubs[0]) setClubId(clubs[0].id);
  }, [clubs, clubId]);

  useEffect(() => {
    if (!clubId || !user) return;
    let cancelled = false;
    setLoading(true);
    setSelected(new Set());
    setError(null);

    void (async () => {
      try {
        const [members, teams] = await Promise.all([
          listClubMembers(clubId),
          loadTeamsForClub(clubId),
        ]);
        if (cancelled) return;

        // Une seule clé membre : les rosters portent l’id de fiche, égal à
        // l’uid du compte (participant du chat) quand la fiche est liée.
        // Admins : badge dérivé des fiches liées (jamais d’uid sans fiche).
        const adminIds = new Set<string>();
        for (const member of members) {
          if (member.accountUid && primaryBadge(member) === "admin") {
            adminIds.add(member.accountUid);
          }
        }

        // Parents : équipes des enfants via parentTeamIds
        const parentTeamIds = new Set(
          (profile?.parentTeamIds ?? []).filter(Boolean),
        );
        const myTeams = teams.filter(
          (team) =>
            rosterContains(team.playerIds, user.uid) ||
            rosterContains(team.coachIds, user.uid) ||
            parentTeamIds.has(team.id),
        );

        const allowedUids = new Set<string>(adminIds);
        for (const team of myTeams) {
          for (const coachId of team.coachIds) {
            if (coachId) allowedUids.add(coachId);
          }
        }
        allowedUids.delete(user.uid);

        const options: TargetOption[] = [];
        const seen = new Set<string>();
        for (const member of members) {
          const badge = primaryBadge(member);
          if (badge !== "admin" && badge !== "coach") continue;
          const accountUid = member.accountUid?.trim();
          if (
            !accountUid ||
            accountUid === user.uid ||
            !allowedUids.has(accountUid) ||
            seen.has(accountUid)
          ) {
            continue;
          }
          seen.add(accountUid);
          options.push({
            uid: accountUid,
            label: member.displayName.trim() || badgeLabel(badge),
            badge,
          });
        }

        setTargets(options);
      } catch {
        if (!cancelled) setError(chatCopy.targetsLoadFailed);
      } finally {
        if (!cancelled) setLoading(false);
      }
    })();

    return () => {
      cancelled = true;
    };
  }, [clubId, user, bureauClubs, familyClubs, profile]);

  function toggleUid(uid: string) {
    setSelected((previous) => {
      const next = new Set(previous);
      if (next.has(uid)) next.delete(uid);
      else next.add(uid);
      return next;
    });
  }

  async function handleStart() {
    if (!clubId || selected.size === 0) return;
    setBusy(true);
    setError(null);
    try {
      const conversationId = await createCoachDm({
        clubId,
        targetUids: [...selected],
      });
      closeCompose();
      openThread({ clubId, conversationId });
    } catch (err) {
      setError(
        err instanceof Error ? err.message : chatCopy.startChatFailed,
      );
    } finally {
      setBusy(false);
    }
  }

  const dialogRef = useDialogA11y({ onClose: closeCompose });

  return (
    <div
      ref={dialogRef}
      className={styles.backdrop}
      role="dialog"
      aria-modal="true"
      aria-labelledby="compose-conversation-title"
    >
      <div className={styles.panel}>
        <header className={styles.header}>
          <div>
            <p className={styles.eyebrow}>{chatCopy.chatEntry}</p>
            <h3 id="compose-conversation-title" className={styles.title}>
              {chatCopy.newConversation}
            </h3>
            <p className={styles.hint}>{chatCopy.newConversationHint}</p>
          </div>
          <button
            type="button"
            className={styles.close}
            aria-label={chatCopy.close}
            onClick={closeCompose}
          >
            ×
          </button>
        </header>

        <label className={styles.label}>
          {chatCopy.clubLabel}
          <select
            className={styles.select}
            value={clubId}
            onChange={(e) => setClubId(e.target.value)}
          >
            {clubs.map((club) => (
              <option key={club.id} value={club.id}>
                {club.name}
              </option>
            ))}
          </select>
        </label>

        <p id="compose-targets-title" className={styles.sectionTitle}>
          {chatCopy.pickTargets}
        </p>
        <div
          className={styles.list}
          role="group"
          aria-labelledby="compose-targets-title"
          aria-busy={loading || undefined}
        >
          {loading ? (
            <InlineLogoLoader size={40} message={chatCopy.loading} />
          ) : targets.length === 0 ? (
            <p className={styles.empty}>{chatCopy.noTargets}</p>
          ) : (
            targets.map((target) => (
              <label key={target.uid} className={styles.row}>
                <input
                  type="checkbox"
                  checked={selected.has(target.uid)}
                  onChange={() => toggleUid(target.uid)}
                />
                <span>
                  <strong>{target.label}</strong>
                  <span className={styles.role}>
                    {badgeLabel(target.badge)}
                  </span>
                </span>
              </label>
            ))
          )}
        </div>

        {error ? (
          <p className={styles.error} role="alert">
            {error}
          </p>
        ) : null}

        <div className={styles.footer}>
          <button
            type="button"
            className={styles.secondary}
            onClick={closeCompose}
          >
            {chatCopy.cancel}
          </button>
          <button
            type="button"
            className={styles.primary}
            disabled={busy || selected.size === 0}
            onClick={() => void handleStart()}
          >
            {busy ? chatCopy.startingChat : chatCopy.startChat}
          </button>
        </div>
      </div>
    </div>
  );
}
