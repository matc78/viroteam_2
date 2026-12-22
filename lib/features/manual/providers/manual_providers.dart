import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/feature_flags.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/chat/providers/chat_messaging_live_provider.dart';
import 'package:viro_team_v2/features/club/providers/club_access_providers.dart';
import 'package:viro_team_v2/features/clubs/providers/user_clubs_provider.dart';
import 'package:viro_team_v2/features/manual/data/manual_catalog.dart';
import 'package:viro_team_v2/features/manual/models/manual_club.dart';
import 'package:viro_team_v2/features/manual/models/manual_entry.dart';
import 'package:viro_team_v2/services/federation/federation_provider.dart';
import 'package:viro_team_v2/services/lineup/lineup_formations.dart';

/// `true` si [entry] existe dans un club de ce [sport], messagerie ouverte ou
/// non ([chatLive]).
bool isManualEntryVisible(
  ManualEntry entry, {
  required bool chatLive,
  required String? sport,
}) => switch (entry.visibility) {
  ManualVisibility.always => true,
  ManualVisibility.chat => chatLive,
  ManualVisibility.federation => FederationProvider.forSport(sport) != null,
  ManualVisibility.lineup =>
    FeatureFlags.matchLineupLive && lineupSportFor(sport) != null,
};

/// Parmi [clubs], ceux où [entry] existe et où le compte a le droit de s'en
/// servir ; sinon la cause de refus la plus proche d'un accès.
ManualEntryAccess resolveManualEntryAccess(
  ManualEntry entry,
  List<ManualClub> clubs, {
  required bool chatLive,
}) {
  final allowed = [
    for (final (:club, :access) in clubs)
      if (isManualEntryVisible(entry, chatLive: chatLive, sport: club.sport) &&
          entry.requirement.denialFor(access) == null)
        club,
  ];
  if (allowed.isNotEmpty) return (clubs: allowed, denial: null);
  final denials = [
    for (final (:club, :access) in clubs)
      if (isManualEntryVisible(entry, chatLive: chatLive, sport: club.sport))
        ?entry.requirement.denialFor(access),
  ]..sort((a, b) => a.index.compareTo(b.index));
  return (clubs: const [], denial: denials.firstOrNull);
}

/// Fiche « À la une » du [day] : la sélection tourne d'un cran par jour ; une
/// fiche absente de [candidates] laisse sa place à la suivante.
ManualEntry? pickFeaturedEntry(List<ManualEntry> candidates, DateTime day) {
  final byId = {for (final entry in candidates) entry.id: entry};
  final dayOfYear = DateTime.utc(
    day.year,
    day.month,
    day.day,
  ).difference(DateTime.utc(day.year)).inDays;
  for (var i = 0; i < manualFeaturedIds.length; i++) {
    final id = manualFeaturedIds[(dayOfYear + i) % manualFeaturedIds.length];
    final entry = byId[id];
    if (entry != null) return entry;
  }
  return null;
}

/// Tous les clubs où le compte a une fiche membre, avec ses droits dans
/// chacun (un club suivi seulement comme parent n'y est pas).
final manualClubsProvider = Provider<List<ManualClub>>((ref) {
  final clubs = ref.watch(userClubsProvider).value ?? const [];
  return [
    for (final entry in clubs)
      if (entry.isLicensed)
        (
          club: entry.club,
          access: ref.watch(clubAccessProvider(entry.club.id)),
        ),
  ];
});

/// `true` tant que le compte, ses clubs ou ses droits ne sont pas chargés. Un
/// simple rafraîchissement ne compte pas : la page garde sa recherche.
final manualLoadingProvider = Provider<bool>((ref) {
  if (ref.watch(firestoreAuthReadyProvider).isLoading) return true;
  final user = ref.watch(viroUserProvider);
  if (user.isLoading && user.value == null) return true;
  final clubs = ref.watch(userClubsProvider);
  if (clubs.isLoading && (clubs.value?.isEmpty ?? true)) return true;
  return ref
      .watch(manualClubsProvider)
      .any((entry) => ref.watch(clubAccessLoadingProvider(entry.club.id)));
});

/// Mode d'emploi ouvert au compte : admin ou coach dans au moins un club.
final canOpenManualProvider = Provider<bool>(
  (ref) => ref
      .watch(manualClubsProvider)
      .any((entry) => entry.access.isAdmin || entry.access.isTeamCoach),
);

/// Fiches qui existent dans au moins un club du compte : seule source de la
/// page, des rubriques, de la recherche et des fiches.
final manualEntriesProvider = Provider<List<ManualEntry>>((ref) {
  final clubs = ref.watch(manualClubsProvider);
  final chatLive = ref.watch(chatMessagingLiveProvider);
  return [
    for (final entry in manualCatalog)
      if (clubs.any(
        (it) => isManualEntryVisible(
          entry,
          chatLive: chatLive,
          sport: it.club.sport,
        ),
      ))
        entry,
  ];
});

/// Clubs où le compte peut utiliser une fiche.
final manualEntryAccessProvider =
    Provider.family<ManualEntryAccess, ManualEntry>(
      (ref, entry) => resolveManualEntryAccess(
        entry,
        ref.watch(manualClubsProvider),
        chatLive: ref.watch(chatMessagingLiveProvider),
      ),
    );

/// Fiche « À la une » du jour, parmi celles utilisables dans un club.
final manualFeaturedProvider = Provider.autoDispose<ManualEntry?>(
  (ref) => pickFeaturedEntry([
    for (final entry in ref.watch(manualEntriesProvider))
      if (ref.watch(manualEntryAccessProvider(entry)).clubs.isNotEmpty) entry,
  ], DateTime.now()),
);

/// Fiches du carrousel « Les plus utiles », dans l'ordre éditorial.
final manualUsefulProvider = Provider<List<ManualEntry>>((ref) {
  final byId = {
    for (final entry in ref.watch(manualEntriesProvider)) entry.id: entry,
  };
  return [for (final id in manualUsefulIds) ?byId[id]];
});
