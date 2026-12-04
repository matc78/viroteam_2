import { StatusBadge } from "@/components/ui/StatusBadge";
import {
  registrationCopy,
  registrationTone,
  type RegistrationStatus,
} from "@/lib/copy/registrationCopy";

/**
 * Statut d'inscription d'une fiche (Inscrit, Pas encore inscrit, À inviter…) :
 * même libellé et même ton sur toutes les pages du bureau.
 */
export function RegistrationBadge({ status }: { status: RegistrationStatus }) {
  return (
    <StatusBadge tone={registrationTone[status]}>
      {registrationCopy[status]}
    </StatusBadge>
  );
}
