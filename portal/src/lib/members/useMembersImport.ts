"use client";

import { useToast } from "@/components/ToastProvider";
import type { User } from "firebase/auth";
import type { ClubRecord } from "@/lib/firebase/clubService";
import { sendMemberInvites } from "@/lib/firebase/callableService";
import {
  ClubActivityTypes,
  logClubActivity,
} from "@/lib/firebase/activityService";
import {
  addMemberWithInvitation,
  addMemberWithoutInvitation,
  updateMemberLicense,
  updateMemberPermissions,
  updatePendingMemberNames,
  updatePendingMemberProfile,
} from "@/lib/firebase/memberService";
import {
  addMemberToTeam,
  createTeam,
  removeMemberFromTeam,
  updateTeam,
} from "@/lib/firebase/teamService";
import { PERMISSION_ADMIN } from "@/lib/auth/permissions";
import {
  type MemberImportReport,
  type MembersImportPlan,
} from "@/lib/members/membersCsv";
import { type MembersPageData } from "@/lib/members/membersView";

/**
 * Import CSV des membres : crée les équipes manquantes, crée / met à jour
 * les fiches, affecte les équipes, puis envoie éventuellement les
 * invitations par lots. Tout est consigné dans un rapport affiché dans le
 * dialogue ; la première écriture en échec interrompt l’import (les lignes
 * déjà traitées seront mises à jour lors d’un réimport).
 */
export function useMembersImport({
  activeClub,
  user,
  data,
  canEditRights,
  setBusy,
  setActionError,
  setImportReport,
  reload,
}: {
  activeClub: ClubRecord | null;
  user: User | null;
  data: MembersPageData | null;
  /** Droit Administrateur : attribue le rôle `admin` du CSV. */
  canEditRights: boolean;
  setBusy: (busy: boolean) => void;
  setActionError: (error: string | null) => void;
  setImportReport: (report: MemberImportReport | null) => void;
  reload: () => void;
}) {
  const { showToast } = useToast();

  async function handleImport(
    plan: MembersImportPlan,
    meta: { sendInvites: boolean },
  ) {
    if (!activeClub || !user || !data) return;
    if (plan.blockingErrors.length > 0) {
      setActionError(
        "Import impossible : le fichier contient des erreurs. Corrigez-le puis réessayez.",
      );
      return;
    }

    setBusy(true);
    setActionError(null);

    const report: MemberImportReport = {
      created: 0,
      updated: 0,
      teamsCreated: 0,
      teamsUpdated: 0,
      failed: 0,
      errors: [],
      warnings: [],
      inviteableMemberIds: [],
      emailsSent: 0,
    };

    const teamsByName = new Map(
      data.teams.map((team) => [
        team.name.trim().toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, ""),
        { id: team.id, name: team.name, category: team.category },
      ]),
    );

    const normalizeTeamKey = (name: string) =>
      name
        .trim()
        .toLowerCase()
        .normalize("NFD")
        .replace(/[\u0300-\u036f]/g, "");

    try {
      let importAborted = false;

      for (const teamAction of plan.teamsToCreate) {
        try {
          const teamId = await createTeam({
            clubId: activeClub.id,
            name: teamAction.name,
            category: teamAction.category,
          });
          teamsByName.set(normalizeTeamKey(teamAction.name), {
            id: teamId,
            name: teamAction.name,
            category: teamAction.category,
          });
          report.teamsCreated += 1;
        } catch (err: unknown) {
          report.failed += 1;
          report.errors.push(
            `Équipe « ${teamAction.name} » : ${
              err instanceof Error ? err.message : "création impossible"
            }. Corrigez puis réessayez.`,
          );
          importAborted = true;
        }
      }

      for (const teamAction of plan.teamsToUpdate) {
        if (importAborted) break;
        if (!teamAction.existingTeamId) continue;
        try {
          await updateTeam({
            clubId: activeClub.id,
            teamId: teamAction.existingTeamId,
            category: teamAction.category,
          });
          const key = normalizeTeamKey(teamAction.name);
          const previous = teamsByName.get(key);
          if (previous) {
            teamsByName.set(key, {
              ...previous,
              category: teamAction.category,
            });
          }
          report.teamsUpdated += 1;
        } catch (err: unknown) {
          report.failed += 1;
          report.errors.push(
            `Équipe « ${teamAction.name} » : ${
              err instanceof Error ? err.message : "mise à jour impossible"
            }. Corrigez puis réessayez.`,
          );
          importAborted = true;
        }
      }

      // Si une équipe a échoué, on ne touche pas aux membres — mais on a déjà
      // listé toutes les erreurs d’équipes rencontrées ci-dessus.
      const existingById = new Map(
        data.members.map((member) => [member.memberId, member]),
      );

      if (!importAborted) {
        for (const action of plan.memberActions) {
          try {
            let memberId = action.existingMemberId;

            if (action.action === "create" || !memberId) {

              if (action.email.trim() && meta.sendInvites) {
                // Invitation créée tout de suite : le mail Brevo part juste après.
                const result = await addMemberWithInvitation({
                  clubId: activeClub.id,
                  firstName: action.firstName,
                  lastName: action.lastName,
                  sentByUid: user.uid,
                  club: activeClub,
                  email: action.email,
                  logActivity: false,
                });
                memberId = result.member.memberId;
              } else {
                // Sans envoi immédiat : e-mail éventuel stocké, invite via Activation.
                const member = await addMemberWithoutInvitation({
                  clubId: activeClub.id,
                  firstName: action.firstName,
                  lastName: action.lastName,
                  sentByUid: user.uid,
                  email: action.email.trim() || undefined,
                  logActivity: false,
                });
                memberId = member.memberId;
              }
              report.created += 1;
              // Colonne `role` = admin : droit Administrateur, fiches créées
              // seulement (une fiche existante garde ses droits). Exige le
              // droit Administrateur. `coach` : coach de l’équipe, sans droit.
              if (action.role === "admin") {
                if (canEditRights) {
                  await updateMemberPermissions({
                    clubId: activeClub.id,
                    memberId,
                    permissions: [PERMISSION_ADMIN],
                  });
                } else {
                  report.warnings.push(
                    `Ligne ${action.lineNumber} : droit Administrateur non attribué (seul un administrateur peut attribuer des droits).`,
                  );
                }
              }
            } else {
              const existing = existingById.get(memberId);

              if (existing && !existing.hasLinkedAccount) {
                const nameChanged =
                  existing.firstName.trim() !== action.firstName.trim() ||
                  existing.lastName.trim() !== action.lastName.trim();
                const csvEmail = action.email.trim().toLowerCase();
                const existingEmail = (existing.email ?? "").trim().toLowerCase();
                const emailChanged = Boolean(csvEmail) && csvEmail !== existingEmail;
                if (csvEmail && (nameChanged || emailChanged)) {
                  try {
                    await updatePendingMemberProfile({
                      clubId: activeClub.id,
                      memberId,
                      firstName: action.firstName,
                      lastName: action.lastName,
                      email: csvEmail,
                    });
                  } catch (err: unknown) {
                    report.failed += 1;
                    report.errors.push(
                      `Ligne ${action.lineNumber} : profil non mis à jour (${
                        err instanceof Error ? err.message : "échec"
                      }). Corrigez puis réessayez.`,
                    );
                    importAborted = true;
                    break;
                  }
                } else if (nameChanged && !csvEmail) {
                  // Cellule e-mail vide : on ne vide pas l’e-mail existant.
                  try {
                    await updatePendingMemberNames({
                      clubId: activeClub.id,
                      memberId,
                      firstName: action.firstName,
                      lastName: action.lastName,
                    });
                  } catch (err: unknown) {
                    report.failed += 1;
                    report.errors.push(
                      `Ligne ${action.lineNumber} : profil non mis à jour (${
                        err instanceof Error ? err.message : "échec"
                      }). Corrigez puis réessayez.`,
                    );
                    importAborted = true;
                    break;
                  }
                }
              } else if (existing?.hasLinkedAccount && action.email.trim()) {
                // Avertissement non bloquant : le compte lié conserve son e-mail.
                report.warnings.push(
                  `Ligne ${action.lineNumber} : e-mail CSV ignoré (membre déjà inscrit).`,
                );
              }

              report.updated += 1;
            }

            if (action.license.trim()) {
              await updateMemberLicense({
                clubId: activeClub.id,
                memberId,
                license: action.license,
              });
            }

            if (
              action.teamName.trim() &&
              action.role !== "admin" &&
              memberId
            ) {
              const team = teamsByName.get(normalizeTeamKey(action.teamName));
              if (!team) {
                report.failed += 1;
                report.errors.push(
                  `Ligne ${action.lineNumber} : équipe « ${action.teamName} » introuvable après import. Corrigez puis réessayez.`,
                );
                importAborted = true;
                break;
              }
              const rosterRole = action.role === "coach" ? "coach" : "player";
              const existingMember = existingById.get(memberId);
              const previousAssignments = existingMember
                ? existingMember.resolvedTeamIds
                : [];

              await addMemberToTeam({
                clubId: activeClub.id,
                memberId,
                teamId: team.id,
                role: rosterRole,
              });

              for (const previousTeamId of previousAssignments) {
                if (previousTeamId === team.id) continue;
                const previousTeam = data.teams.find(
                  (item) => item.id === previousTeamId,
                );
                if (!previousTeam) continue;
                const wasCoach = previousTeam.coachIds.includes(memberId);
                const wasPlayer = previousTeam.playerIds.includes(memberId);
                if (wasCoach) {
                  await removeMemberFromTeam({
                    clubId: activeClub.id,
                    memberId,
                    teamId: previousTeamId,
                    role: "coach",
                  });
                }
                if (wasPlayer || (!wasCoach && !wasPlayer)) {
                  await removeMemberFromTeam({
                    clubId: activeClub.id,
                    memberId,
                    teamId: previousTeamId,
                    role: "player",
                  });
                }
              }
            }

            const shouldQueueInvite =
              Boolean(action.email.trim()) &&
              Boolean(memberId) &&
              (action.action === "create" ||
                !existingById.get(memberId)?.hasLinkedAccount);
            if (shouldQueueInvite && memberId) {
              report.inviteableMemberIds.push(memberId);
            }
          } catch (err: unknown) {
            report.failed += 1;
            report.errors.push(
              `Ligne ${action.lineNumber} : ${
                err instanceof Error ? err.message : "échec"
              }. Corrigez puis réessayez.`,
            );
            importAborted = true;
            break;
          }
        }
      }

      if (!importAborted && report.created > 0) {
        try {
          await logClubActivity(activeClub.id, {
            type: ClubActivityTypes.membersAdded,
            actorUid: user.uid,
            count: report.created,
            summary:
              report.created === 1
                ? "1 membre importé"
                : `${report.created} membres importés`,
          });
        } catch {
          // Best-effort : l’import métier a déjà réussi.
        }
      }

      if (importAborted) {
        report.errors.unshift(
          "Import interrompu : certaines écritures ont pu déjà être appliquées. Corrigez les erreurs puis réimportez (les lignes déjà traitées seront mises à jour).",
        );
      } else if (
        meta.sendInvites &&
        report.inviteableMemberIds.length > 0
      ) {
        try {
          const chunkSize = 100;
          for (
            let offset = 0;
            offset < report.inviteableMemberIds.length;
            offset += chunkSize
          ) {
            const chunk = report.inviteableMemberIds.slice(
              offset,
              offset + chunkSize,
            );
            const inviteResult = await sendMemberInvites({
              clubId: activeClub.id,
              memberIds: chunk,
            });
            report.emailsSent += inviteResult.sent;
            if (inviteResult.failed > 0 || inviteResult.skipped > 0) {
              report.warnings.push(
                `E-mails : ${inviteResult.sent} envoyé${inviteResult.sent > 1 ? "s" : ""}, ${inviteResult.skipped} ignoré${inviteResult.skipped > 1 ? "s" : ""}, ${inviteResult.failed} échec${inviteResult.failed > 1 ? "s" : ""}.`,
              );
            }
            for (const item of inviteResult.results) {
              if (item.status === "failed" && item.reason) {
                report.warnings.push(
                  `Invitation ${item.memberId} : ${item.reason}`,
                );
              }
            }
          }
        } catch (err: unknown) {
          report.warnings.push(
            `Envoi des invitations : ${
              err instanceof Error ? err.message : "échec"
            }. Réessayez.`,
          );
        }
      }
    } finally {
      setImportReport(report);
      setBusy(false);
      reload();
    }

    if (report.failed > 0) {
      showToast(
        "Import interrompu : vérifiez le rapport puis corrigez le fichier.",
        "error",
      );
    } else if (report.created > 0 || report.updated > 0 || report.teamsCreated > 0) {
      showToast(
        `Import : ${report.created} créé${report.created > 1 ? "s" : ""}, ${report.updated} mis à jour.`,
        "success",
      );
      if (report.warnings.length > 0) {
        const preview = report.warnings.slice(0, 6);
        const remaining = report.warnings.length - preview.length;
        const message = [
          `Import terminé avec ${report.warnings.length} info${
            report.warnings.length > 1 ? "s" : ""
          } :`,
          ...preview,
          remaining > 0
            ? `… et ${remaining} autre${remaining > 1 ? "s" : ""}.`
            : null,
        ]
          .filter(Boolean)
          .join("\n");
        showToast(message, "info", { sticky: true });
      }
    }
  }

  return { handleImport };
}
