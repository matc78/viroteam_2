import styles from "./YouChip.module.css";

/**
 * Seul marqueur « c'est moi » du portail : « toi » sur la ligne du membre
 * connecté, ou `label` (« nous » pour l'équipe du membre au classement).
 */
export function YouChip({
  className,
  label = "toi",
  title = "C’est toi",
}: {
  className?: string;
  label?: string;
  title?: string;
}) {
  return (
    <span
      className={[styles.chip, className].filter(Boolean).join(" ")}
      title={title}
    >
      {label}
    </span>
  );
}

/**
 * True si la fiche membre est celle du compte Auth courant
 * (une fiche liée vit à `members/{uid}`).
 */
export function isCurrentUserMember(
  member: { memberId: string },
  uid: string | null | undefined,
): boolean {
  return Boolean(uid) && member.memberId === uid;
}
