/**
 * True si `pathname` est exactement `route` ou une sous-route.
 * Utile pour les panneaux keep-alive : n’appliquer un deep link / ne
 * stripper une query que sur la route propriétaire.
 */
export function isPortalRoutePath(pathname: string, route: string): boolean {
  return pathname === route || pathname.startsWith(`${route}/`);
}

/**
 * True si `pathname` matche l’une des routes (préfixe inclus).
 */
export function isAnyPortalRoutePath(
  pathname: string,
  routes: readonly string[],
): boolean {
  return routes.some((route) => isPortalRoutePath(pathname, route));
}
