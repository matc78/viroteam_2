/// Point d'entrée unique des routes : réexporte les chemins ([AppRoutes]),
/// les providers go_router et les helpers de redirection.
///
/// Découpage par domaine dans `lib/config/routes/` :
/// - `app_routes.dart` : chemins et constructeurs de chemins typés ;
/// - `router_redirects.dart` : helpers de redirection liés au profil ;
/// - `router_providers.dart` : `routerRefreshProvider` + `goRouterProvider` ;
/// - `route_group_*.dart` : groupes de routes par domaine (core, auth, chat,
///   planning, club, équipes/classements, entraînement, compo, mode d'emploi,
///   réglages).
library;

export 'routes/app_routes.dart';

export 'routes/route_group_chat.dart' show ConversationsSwipeCommit;

export 'routes/router_providers.dart';

export 'routes/router_redirects.dart';
