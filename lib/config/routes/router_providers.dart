import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

import 'package:viro_team_v2/config/deep_links.dart';
import 'package:viro_team_v2/config/routes/app_routes.dart';
import 'package:viro_team_v2/config/routes/route_group_auth.dart';
import 'package:viro_team_v2/config/routes/route_group_chat.dart';
import 'package:viro_team_v2/config/routes/route_group_club.dart';
import 'package:viro_team_v2/config/routes/route_group_core.dart';
import 'package:viro_team_v2/config/routes/route_group_lineup.dart';
import 'package:viro_team_v2/config/routes/route_group_manual.dart';
import 'package:viro_team_v2/config/routes/route_group_planning.dart';
import 'package:viro_team_v2/config/routes/route_group_settings.dart';
import 'package:viro_team_v2/config/routes/route_group_teams.dart';
import 'package:viro_team_v2/config/routes/route_group_training.dart';
import 'package:viro_team_v2/config/routes/router_redirects.dart';
import 'package:viro_team_v2/config/router_refresh.dart';
import 'package:viro_team_v2/config/startup_session_gate.dart';

import 'package:viro_team_v2/features/app_update/providers/app_update_providers.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_audience_providers.dart';
import 'package:viro_team_v2/features/join/providers/pending_invitation_provider.dart';

import 'package:viro_team_v2/providers/session_provider.dart';

final routerRefreshProvider = Provider<RouterRefreshNotifier>((ref) {

  final notifier = RouterRefreshNotifier();

  ref.listen(authStateProvider, (previous, next) => notifier.notify());

  ref.listen(firestoreAuthReadyProvider, (previous, next) => notifier.notify());

  ref.listen(viroUserProvider, (previous, next) => notifier.notify());

  ref.listen(sessionProvider, (previous, next) => notifier.notify());

  ref.listen(pendingInvitationProvider, (previous, next) => notifier.notify());

  ref.listen(signUpIntentProvider, (previous, next) => notifier.notify());

  ref.listen(appUpdateRequiredProvider, (previous, next) => notifier.notify());

  ref.onDispose(notifier.dispose);

  return notifier;

});

final goRouterProvider = Provider<GoRouter>((ref) {

  final refresh = ref.watch(routerRefreshProvider);



  return GoRouter(

    initialLocation: AppRoutes.loading,

    refreshListenable: refresh,

    observers: [
      // Écrans PostHog : nom = motif de route (`/club/:clubId`), sans id.
      PosthogObserver(),
    ],

    redirect: (context, state) {

      final auth = ref.read(authStateProvider);

      final firestoreAuth = ref.read(firestoreAuthReadyProvider);

      final profile = ref.read(viroUserProvider);

      final pending = ref.read(pendingInvitationProvider);



      final path = state.matchedLocation;

      // Mise à jour obligatoire : prioritaire sur tout le reste (auth comprise).
      final updateCheck = ref.read(appUpdateRequiredProvider);

      if (updateCheck.value ?? false) {
        return path == AppRoutes.updateRequired
            ? null
            : AppRoutes.updateRequiredPath(from: state.uri);
      }

      if (path == AppRoutes.updateRequired) {
        return AppRoutes.afterUpdateRequired(state.uri);
      }

      final isAuth = auth.maybeWhen(data: (u) => u != null, orElse: () => false);

      final user = profile.maybeWhen(data: (u) => u, orElse: () => null);

      // Refus Firestore / App Check : écran stable, pas le chargement en
      // boucle et pas Bienvenue (ça ressemblerait à une déconnexion).
      final startupFailure = StartupSessionGate.blockFailure(
        firestoreAuth: firestoreAuth,
        profile: profile,
      );
      final startupBlocked = isAuth && startupFailure != null;
      if (startupBlocked) {
        return path == AppRoutes.startupBlocked
            ? null
            : AppRoutes.startupBlocked;
      }
      if (path == AppRoutes.startupBlocked) {
        return AppRoutes.loading;
      }

      // Tant que la version minimale n'est pas connue (au plus
      // `appUpdateCheckTimeout`), on reste sur le chargement : un utilisateur
      // à bloquer ne doit pas entrevoir l'accueil.
      final sessionResolving = StartupSessionGate.stillResolving(
        updateKnown: updateCheck.hasValue,
        authLoading: auth.isLoading,
        signedIn: isAuth,
        firestoreAuthLoading: firestoreAuth.isLoading,
        profileLoading: profile.isLoading,
        blocked: startupBlocked,
      );



      final isPublic = path == AppRoutes.entry ||

          path == AppRoutes.login ||

          path == AppRoutes.signup ||

          path == AppRoutes.join ||

          (kDebugMode && path == AppRoutes.designPreview);



      if (sessionResolving) {

        return path == AppRoutes.loading ? null : AppRoutes.loading;

      }

      // Lien d’invitation reçu pendant le chargement (app à froid) : on
      // l’ouvre dès que la session est connue, quel que soit l’état du
      // compte. Les règles ci-dessous laissent passer `/join`.
      if (path == AppRoutes.loading) {
        final joinLink =
            ref.read(pendingDeepLinkProvider.notifier).consumeJoin();
        if (joinLink != null) return joinLink.route;
      }



      if (!isAuth) {

        if (path == AppRoutes.joinPreview && pending.hasInvitation) {

          return null;

        }

        if (path == AppRoutes.loading) {

          return AppRoutes.entry;

        }

        if (!isPublic && path != AppRoutes.joinPreview) {

          return AppRoutes.entry;

        }

        return null;

      }



      if (user == null) {
        const allowedWithoutProfile = {
          AppRoutes.entry,
          AppRoutes.join,
          AppRoutes.joinPreview,
          AppRoutes.signup,
        };

        String completeProfileLocation() {
          final intentFromQuery = state.uri.queryParameters['intent'];
          final intentParam = intentFromQuery == 'join' || intentFromQuery == 'founder'
              ? intentFromQuery!
              : (ref.read(signUpIntentProvider) == SignUpIntent.join
                  ? 'join'
                  : 'founder');
          final params = <String, String>{
            'complete': '1',
            'intent': intentParam,
          };
          final code = state.uri.queryParameters['code'];
          if (code != null && code.isNotEmpty) params['code'] = code;
          return Uri(
            path: AppRoutes.signup,
            queryParameters: params,
          ).toString();
        }

        // Auth sans fiche : login / clubSetup → complete=1 (persistant).
        // Pas de redirect auto depuis /signup brut : ça casserait le submit
        // email (Auth créé avant la fiche Firestore).
        if (path == AppRoutes.login || path == AppRoutes.clubSetup) {
          return completeProfileLocation();
        }

        if (allowedWithoutProfile.contains(path)) {
          return null;
        }

        return AppRoutes.entry;
      }



      final inSetup = path == AppRoutes.clubSetup;

      final nameIncomplete = user.firstName.trim().isEmpty ||
          user.lastName.trim().isEmpty;

      final needsNameConfirmation = !user.hasClubs &&
          !user.profileCompleted &&
          nameIncomplete;

      // Parcours d’invitation en cours (écran `/join*` ou invitation en
      // attente) : jamais détourné vers la création de club.
      final inInvitationFlow = isInvitationPath(path) || pending.hasInvitation;

      if (needsNameConfirmation) {
        final completingProfile = path == AppRoutes.signup &&
            state.uri.queryParameters['complete'] == '1';
        if (!completingProfile) {
          return completeNamesLocation(
            intent: ref.read(signUpIntentProvider),
            inInvitationFlow: inInvitationFlow,
            code: path == AppRoutes.join
                ? state.uri.queryParameters['code']
                : null,
          );
        }
      } else if (!inSetup &&
          needsClubSetupRedirect(
            user: user,
            intent: ref.read(signUpIntentProvider),
            inInvitationFlow: inInvitationFlow,
          )) {
        return AppRoutes.clubSetup;
      }



      if (path == AppRoutes.entry ||

          path == AppRoutes.login ||

          path == AppRoutes.signup ||

          path == AppRoutes.loading) {

        // Noms à confirmer : rester sur signup?complete=1.
        if (path == AppRoutes.signup &&
            state.uri.queryParameters['complete'] == '1' &&
            needsNameConfirmation) {
          return null;
        }

        // Invitation en attente (ex. « utiliser un autre compte » puis
        // connexion) : prioritaire pour tous les comptes, avec ou sans club.
        if (pending.hasInvitation) {

          return AppRoutes.joinPreview;

        }

        if (user.hasClubs) {
          // Push / lien reçu avant que la session soit prête : on y va
          // directement au lieu de l’accueil.
          final pendingLink =
              ref.read(pendingDeepLinkProvider.notifier).consume();
          final target = pendingDeepLinkTarget(pendingLink, user);
          // Club + enfant du lien, y compris vers `/home` (push RSVP).
          final linkClubId = pendingDeepLinkClubToApply(pendingLink, user);
          if (linkClubId != null) {
            // Pas de mutation de provider pendant la résolution de route.
            Future.microtask(() {
              if (ref.read(sessionProvider).activeClubId != linkClubId) {
                ref.read(sessionProvider.notifier).setActiveClub(linkClubId);
              }
              selectDeepLinkChild(
                select: (clubId, memberId) => ref
                    .read(clubAudienceSelectionProvider.notifier)
                    .select(clubId: clubId, memberId: memberId),
                user: user,
                clubId: linkClubId,
                memberId: pendingLink?.memberId,
              );
            });
          }
          return target;

        }

        return AppRoutes.entry;

      }



      return null;

    },

    routes: [
      ...coreRoutes(),
      ...authRoutes(),
      ...chatRoutes(ref),
      ...planningRoutes(),
      ...settingsRoutes(),
      ...clubRoutes(),
      ...teamsRoutes(),
      ...trainingRoutes(),
      ...lineupRoutes(),
      ...manualRoutes(),
    ],

  );

});
