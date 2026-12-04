import { isPortalRoutePath } from "./portalRoute";

/**
 * Id d’équipe issu de `?team=` destiné au panneau Équipes.
 * Hors `/teams`, renvoie null : le panneau est keep-alive et ne doit pas
 * consommer / effacer `?team=` d’une autre route (ex. Présences).
 */
export function teamsPanelDeepLinkTeamId(
  pathname: string,
  teamQuery: string | null,
): string | null {
  if (!teamQuery) return null;
  if (!isPortalRoutePath(pathname, "/teams")) return null;
  return teamQuery;
}
