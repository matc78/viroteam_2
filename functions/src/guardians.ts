/**
 * Point d'entrée guardians : réexports des callables et du garde
 * `assertCanActForMember` (utilisé par index.ts et stripe/checkout).
 *
 * Les implémentations vivent dans ./guardians/ :
 * - shared.ts : constantes, refs Firestore, helpers de liens parent↔enfant ;
 * - linking.ts : invitation + activation du lien guardian ;
 * - inviteAdmin.ts : révocation / e-mail / prolongation / renvoi d'invitation ;
 * - events.ts : RSVP et « vu » sur un événement.
 */

export { assertCanActForMember } from "./guardians/shared";

export {
  inviteGuardian,
  inviteGuardianDev,
  linkGuardian,
  linkGuardianDev,
} from "./guardians/linking";

export {
  revokeGuardian,
  revokeGuardianDev,
  updateGuardianInviteEmail,
  updateGuardianInviteEmailDev,
  extendGuardianInvite,
  extendGuardianInviteDev,
  regenerateGuardianInvite,
  regenerateGuardianInviteDev,
} from "./guardians/inviteAdmin";

export {
  setEventRsvp,
  setEventRsvpDev,
  markEventSeen,
  markEventSeenDev,
} from "./guardians/events";
