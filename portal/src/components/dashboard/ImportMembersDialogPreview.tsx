import type { MemberImportReport, MembersImportPlan } from "@/lib/members/membersCsv";
import styles from "./ImportMembersDialog.module.css";
import {
  importRoleLabel,
  pluralLabel,
  PREVIEW_MEMBER_LIMIT,
  PREVIEW_TEAM_LIMIT,
} from "./ImportMembersDialogHelpers";

/** Aperçu compact des équipes et membres concernés par l’import. */
export function ImportPlanPreview({
  plan,
  title = "Prévisualisation",
}: {
  plan: MembersImportPlan;
  title?: string;
}) {
  const previewTeams = [
    ...plan.teamsToCreate.map((team) => ({
      key: `create-${team.name}`,
      name: team.name,
      category: team.category,
      tone: "create" as const,
    })),
    ...plan.teamsToUpdate.map((team) => ({
      key: `update-${team.name}`,
      name: team.name,
      category: team.category,
      tone: "update" as const,
    })),
  ].slice(0, PREVIEW_TEAM_LIMIT);

  const previewMembers = plan.memberActions.slice(0, PREVIEW_MEMBER_LIMIT);
  const remainingTeams =
    plan.teamsToCreate.length + plan.teamsToUpdate.length - previewTeams.length;
  const remainingMembers = plan.memberActions.length - previewMembers.length;

  if (previewTeams.length === 0 && previewMembers.length === 0) {
    return null;
  }

  return (
    <div className={styles.previewSample}>
      <p className={styles.previewSampleTitle}>{title}</p>
      {previewTeams.length > 0 ? (
        <div className={styles.previewSection}>
          <p className={styles.previewSectionLabel}>Équipes</p>
          <ul className={styles.previewCards}>
            {previewTeams.map((team) => (
              <li
                key={team.key}
                className={styles.previewCard}
                data-tone={team.tone}
              >
                <span className={styles.previewCardName}>{team.name}</span>
                <span className={styles.previewCardMeta}>
                  {team.category || "Sans catégorie"}
                </span>
              </li>
            ))}
          </ul>
          {remainingTeams > 0 ? (
            <p className={styles.previewMore}>
              +{remainingTeams} autre{remainingTeams > 1 ? "s" : ""} équipe
              {remainingTeams > 1 ? "s" : ""}
            </p>
          ) : null}
        </div>
      ) : null}
      {previewMembers.length > 0 ? (
        <div className={styles.previewSection}>
          <p className={styles.previewSectionLabel}>Membres</p>
          <ul className={styles.previewCards}>
            {previewMembers.map((action) => (
              <li
                key={action.lineNumber}
                className={styles.previewCard}
                data-tone={action.action === "update" ? "update" : "create"}
              >
                <span className={styles.previewCardName}>
                  {action.firstName} {action.lastName}
                </span>
                <span className={styles.previewCardMeta}>
                  {importRoleLabel(action.role)}
                  {action.teamIgnoredForAdmin
                    ? " · hors équipe"
                    : action.teamName
                      ? ` · ${action.teamName}`
                      : ""}
                </span>
              </li>
            ))}
          </ul>
          {remainingMembers > 0 ? (
            <p className={styles.previewMore}>
              +{remainingMembers} autre
              {remainingMembers > 1 ? "s" : ""} membre
              {remainingMembers > 1 ? "s" : ""}
            </p>
          ) : null}
        </div>
      ) : null}
    </div>
  );
}

/** Compteurs d’un plan d’import (avant confirmation). */
export function ImportPlanStats({ plan }: { plan: MembersImportPlan }) {
  const chips = [
    {
      key: "create",
      label: "À créer",
      value: plan.stats.createMembers,
      tone: "ok",
    },
    {
      key: "update",
      label: "À mettre à jour",
      value: plan.stats.updateMembers,
      tone: "warn",
    },
    {
      key: "teamsCreate",
      label: pluralLabel(
        plan.stats.createTeams,
        "Équipe nouvelle",
        "Équipes nouvelles",
      ),
      value: plan.stats.createTeams,
      tone: "ok",
    },
    {
      key: "teamsUpdate",
      label: pluralLabel(
        plan.stats.updateTeams,
        "Équipe maj",
        "Équipes maj",
      ),
      value: plan.stats.updateTeams,
      tone: "warn",
    },
    {
      key: "withoutEmail",
      label: pluralLabel(
        plan.stats.withoutEmail,
        "Sans e-mail",
        "Sans e-mail",
      ),
      value: plan.stats.withoutEmail,
      tone: "info",
    },
  ].filter((chip) => chip.value > 0);

  if (chips.length === 0) return null;

  return (
    <ul className={styles.statGrid} aria-label="Résumé de l’import">
      {chips.map((chip) => (
        <li key={chip.key} className={styles.statChip} data-tone={chip.tone}>
          <span className={styles.statValue}>{chip.value}</span>
          <span className={styles.statLabel}>{chip.label}</span>
        </li>
      ))}
    </ul>
  );
}

/** Compteurs du rapport après exécution. */
export function ImportReportStats({ report }: { report: MemberImportReport }) {
  const chips = [
    {
      key: "created",
      label: pluralLabel(report.created, "Créé", "Créés"),
      value: report.created,
      tone: "ok",
    },
    {
      key: "updated",
      label: "Mis à jour",
      value: report.updated,
      tone: "warn",
    },
    {
      key: "teamsCreated",
      label: pluralLabel(
        report.teamsCreated,
        "Équipe créée",
        "Équipes créées",
      ),
      value: report.teamsCreated,
      tone: "ok",
    },
    {
      key: "teamsUpdated",
      label: pluralLabel(
        report.teamsUpdated,
        "Équipe maj",
        "Équipes maj",
      ),
      value: report.teamsUpdated,
      tone: "warn",
    },
    {
      key: "emails",
      label: pluralLabel(report.emailsSent, "Invitation", "Invitations"),
      value: report.emailsSent,
      tone: "info",
    },
    {
      key: "failed",
      label: pluralLabel(report.failed, "Échec", "Échecs"),
      value: report.failed,
      tone: "error",
    },
  ].filter((chip) => chip.value > 0);

  return (
    <ul className={styles.statGrid} aria-label="Résultat de l’import">
      {chips.map((chip) => (
        <li key={chip.key} className={styles.statChip} data-tone={chip.tone}>
          <span className={styles.statValue}>{chip.value}</span>
          <span className={styles.statLabel}>{chip.label}</span>
        </li>
      ))}
    </ul>
  );
}
