import type { ImportClubRole } from "@/lib/members/membersCsv";

/** Onglet du dialog d'import (format du fichier source). */
export type FormatTab = "csv" | "excel" | "other";

/** Limites d'aperçu compact (équipes / membres) avant confirmation. */
export const PREVIEW_TEAM_LIMIT = 2;
export const PREVIEW_MEMBER_LIMIT = 4;

/** Libellé UI de la colonne `role` : droit Admin, ou place en équipe. */
export function importRoleLabel(role: ImportClubRole): string {
  if (role === "admin") return "Admin (droit)";
  if (role === "coach") return "Entraîneur";
  return "Joueur";
}

/** Libellé FR singulier/pluriel selon le compteur (0 et 1 → singulier). */
export function pluralLabel(
  count: number,
  singular: string,
  plural: string,
): string {
  return count > 1 ? plural : singular;
}
