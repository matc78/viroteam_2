import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_bench.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_court.dart';
import 'package:viro_team_v2/features/members/providers/member_providers.dart';
import 'package:viro_team_v2/features/training/providers/training_providers.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/club_member.dart';
import 'package:viro_team_v2/models/match_lineup.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/services/lineup/lineup_logic.dart';
import 'package:viro_team_v2/services/lineup/match_lineup_service.dart';
import 'package:viro_team_v2/widgets/common/viro_avatar_stack.dart';

/// Identifiants club / match / équipe pour le contrôleur de compo.
typedef MatchLineupArgs = ({String clubId, String eventId, String teamId});

/// État éditable de la compo de match (slots, sélection, source, dirty).
class MatchLineupState {
  const MatchLineupState({
    this.slots = LineupSlots.empty,
    this.selectedId,
    this.sourceLineupName,
    this.sourceLineupId,
    this.dirty = false,
    this.validating = false,
  });

  /// Placement courant (zones + libéro).
  final LineupSlots slots;

  /// Joueur surligné en attente d'un tap sur une case, ou `null`.
  final String? selectedId;

  /// Nom de la compo enregistrée dont on est parti, si applicable.
  final String? sourceLineupName;

  /// Id de la compo enregistrée source, si applicable.
  final String? sourceLineupId;

  /// `true` si modifié depuis le dernier chargement / validation.
  final bool dirty;

  /// `true` pendant l'écriture de [MatchLineupController.validate].
  final bool validating;

  /// Copie avec les champs fournis ([clearSelection] retire la sélection).
  MatchLineupState copyWith({
    LineupSlots? slots,
    String? selectedId,
    String? sourceLineupName,
    String? sourceLineupId,
    bool? dirty,
    bool? validating,
    bool clearSelection = false,
    bool clearSource = false,
  }) => MatchLineupState(
    slots: slots ?? this.slots,
    selectedId: clearSelection ? null : (selectedId ?? this.selectedId),
    sourceLineupName: clearSource
        ? null
        : (sourceLineupName ?? this.sourceLineupName),
    sourceLineupId: clearSource
        ? null
        : (sourceLineupId ?? this.sourceLineupId),
    dirty: dirty ?? this.dirty,
    validating: validating ?? this.validating,
  );
}

/// Vue dérivée pour l'écran : jetons terrain / banc + compteur enregistrées.
class MatchLineupView {
  const MatchLineupView({
    required this.courtPlayers,
    required this.benchPlayers,
    required this.savedCount,
  });

  /// Infos d'affichage indexées par memberId (terrain + libéro).
  final Map<String, LineupCourtPlayer> courtPlayers;

  /// Convoqués du match (hors exclus), indexés par memberId.
  final Map<String, LineupBenchPlayer> benchPlayers;

  /// Nombre de compos enregistrées de l'équipe.
  final int savedCount;
}

/// Présentation d'une tuile de la feuille des compos enregistrées.
class SavedLineupTileData {
  const SavedLineupTileData({
    required this.lineup,
    required this.avatars,
    required this.warnings,
  });

  /// Compo source.
  final SavedLineup lineup;

  /// Initiales ordonnées (zones puis libéro) face au match courant.
  final List<ViroAvatarStackItem> avatars;

  /// Compteurs « non dispo » / « non confirmés ».
  final ({int unavailable, int unconfirmed}) warnings;
}

/// Événement du match en direct (délègue à [trainingFeedbackServiceProvider]).
final matchLineupEventProvider = StreamProvider.autoDispose
    .family<ClubEvent?, ({String clubId, String eventId})>((ref, target) {
      if (ref.watch(trainingAuthUidProvider) == null) {
        return Stream.value(null);
      }
      return ref
          .watch(trainingFeedbackServiceProvider)
          .watchEvent(clubId: target.clubId, eventId: target.eventId);
    });

/// Compo validée du match (`matchLineups/{teamId}`), ou `null`.
final matchValidatedLineupProvider = StreamProvider.autoDispose
    .family<MatchLineup?, MatchLineupArgs>((ref, args) {
      return ref
          .watch(matchLineupServiceProvider)
          .watchMatch(
            clubId: args.clubId,
            eventId: args.eventId,
            teamId: args.teamId,
          );
    });

/// Compos enregistrées de l'équipe, triées par `updatedAt` décroissant.
final savedLineupsProvider = StreamProvider.autoDispose
    .family<List<SavedLineup>, ({String clubId, String teamId})>((ref, target) {
      return ref
          .watch(matchLineupServiceProvider)
          .watchSaved(clubId: target.clubId, teamId: target.teamId);
    });

/// Construit avatars + alertes d'une [SavedLineup] face au [event] courant.
SavedLineupTileData buildSavedLineupTileData({
  required SavedLineup lineup,
  required ClubEvent event,
  required Map<String, ClubMember> membersById,
}) {
  final copy = AppCopy.lineup;
  final avatars = <ViroAvatarStackItem>[];
  for (final zone in lineupZoneDisplayOrder) {
    final memberId = lineup.slots.zones[zone];
    if (memberId == null) continue;
    avatars.add(
      _savedAvatarItem(
        memberId: memberId,
        membersById: membersById,
        event: event,
        copy: copy,
      ),
    );
  }
  final liberoId = lineup.slots.liberoId;
  if (liberoId != null) {
    avatars.add(
      _savedAvatarItem(
        memberId: liberoId,
        membersById: membersById,
        event: event,
        copy: copy,
        libero: true,
      ),
    );
  }
  return SavedLineupTileData(
    lineup: lineup,
    avatars: avatars,
    warnings: lineupWarnings(lineup.slots, event),
  );
}

ViroAvatarStackItem _savedAvatarItem({
  required String memberId,
  required Map<String, ClubMember> membersById,
  required ClubEvent event,
  required AppCopyLineup copy,
  bool libero = false,
}) {
  final member = membersById[memberId];
  final status = lineupPlayerStatus(event, memberId);
  final tone = switch (status) {
    LineupPlayerStatus.present =>
      libero ? ViroAvatarTone.libero : ViroAvatarTone.normal,
    LineupPlayerStatus.maybe || LineupPlayerStatus.unanswered =>
      ViroAvatarTone.unconfirmed,
    LineupPlayerStatus.absent => ViroAvatarTone.unavailable,
    LineupPlayerStatus.notConvoked => ViroAvatarTone.notConvoked,
  };
  return ViroAvatarStackItem(
    label: member?.initials ?? copy.unknownMemberInitial,
    tone: tone,
    separated: libero,
  );
}

/// Contrôleur de la compo : sélection, placement, chargement, validation.
class MatchLineupController extends Notifier<MatchLineupState> {
  /// Crée le contrôleur pour [args] (club, événement, équipe).
  MatchLineupController(this.args);

  /// Identifiants du match et de l'équipe.
  final MatchLineupArgs args;

  ClubEvent? _event;
  bool _initializedFromMatch = false;

  MatchLineupApi get _service => ref.read(matchLineupServiceProvider);

  String? get _uid => ref.read(trainingAuthUidProvider);

  @override
  MatchLineupState build() {
    final eventRef = (clubId: args.clubId, eventId: args.eventId);
    // Lecture seule (pas de watch) : un watch rejouerait build() à chaque
    // RSVP et réinitialiserait les slots (Review Focus 2).
    _event = ref.read(matchLineupEventProvider(eventRef)).asData?.value;
    ref.listen<AsyncValue<ClubEvent?>>(
      matchLineupEventProvider(eventRef),
      (_, next) {
        _event = next.asData?.value;
      },
      fireImmediately: true,
    );

    ref.listen<AsyncValue<MatchLineup?>>(
      matchValidatedLineupProvider(args),
      (_, next) {
        if (_initializedFromMatch) return;
        if (!next.hasValue) return;
        _initializedFromMatch = true;
        // Placements déjà faits avant la 1ʳᵉ valeur : ne pas écraser.
        if (state.dirty) return;
        final match = next.requireValue;
        if (match == null) return;
        state = MatchLineupState(
          slots: match.slots,
          sourceLineupId: match.sourceLineupId,
          sourceLineupName: match.sourceLineupName,
        );
      },
      fireImmediately: true,
    );

    return const MatchLineupState();
  }

  /// Sélectionne / désélectionne [memberId] ; un absent encore au banc
  /// n'est pas sélectionnable.
  void tapPlayer(String memberId) {
    if (state.selectedId == memberId) {
      state = state.copyWith(clearSelection: true);
      return;
    }
    final event = _event;
    if (event != null) {
      final onCourt = state.slots.memberIds.contains(memberId);
      final absent =
          lineupPlayerStatus(event, memberId) == LineupPlayerStatus.absent;
      if (absent && !onCourt) return;
    }
    state = state.copyWith(selectedId: memberId);
  }

  /// Place le joueur sélectionné sur [spot] (ou ne fait rien sans sélection).
  void tapSpot(LineupSpot spot) {
    final selectedId = state.selectedId;
    if (selectedId == null) return;
    _place(selectedId, spot);
  }

  /// Dépose [memberId] sur [spot] (glisser-déposer).
  void drop(String memberId, LineupSpot spot) {
    final event = _event;
    if (event != null) {
      final onCourt = state.slots.memberIds.contains(memberId);
      final absent =
          lineupPlayerStatus(event, memberId) == LineupPlayerStatus.absent;
      if (absent && !onCourt && spot is! BenchSpot) return;
    }
    _place(memberId, spot);
  }

  void _place(String memberId, LineupSpot spot) {
    state = state.copyWith(
      slots: placePlayer(state.slots, memberId, spot),
      clearSelection: true,
      dirty: true,
    );
  }

  /// Charge [saved] en filtrant les non convoqués ; renseigne la source.
  ///
  /// Retourne le nombre de cases laissées vides ([emptied]).
  int load(SavedLineup saved, ClubEvent event) {
    final loaded = loadSavedLineup(saved, event);
    state = MatchLineupState(
      slots: loaded.slots,
      sourceLineupId: saved.id,
      sourceLineupName: saved.name,
      dirty: true,
    );
    return loaded.emptied;
  }

  /// Écrit la compo courante sur le match (y compris vide).
  Future<void> validate() async {
    if (state.validating) return;
    final uid = _uid;
    if (uid == null) return;
    state = state.copyWith(validating: true);
    try {
      await _service.validateMatch(
        clubId: args.clubId,
        eventId: args.eventId,
        teamId: args.teamId,
        uid: uid,
        slots: state.slots,
        sourceLineupId: state.sourceLineupId,
        sourceLineupName: state.sourceLineupName,
      );
      state = state.copyWith(dirty: false, validating: false);
    } catch (_) {
      state = state.copyWith(validating: false);
      rethrow;
    }
  }

  /// Enregistre la compo courante sous [name] dans la bibliothèque d'équipe.
  Future<SaveLineupResult> saveAs(String name) async {
    final uid = _uid;
    if (uid == null) {
      throw StateError('session absente');
    }
    return _service.saveNamed(
      clubId: args.clubId,
      teamId: args.teamId,
      uid: uid,
      name: name,
      slots: state.slots,
    );
  }
}

/// Contrôleur de compo, vivant tant que l'écran est monté.
final matchLineupControllerProvider = NotifierProvider.autoDispose
    .family<MatchLineupController, MatchLineupState, MatchLineupArgs>(
      MatchLineupController.new,
    );

/// Terrain + banc + compteur dérivés (pas de calcul dans [build] de l'écran).
final matchLineupViewProvider = Provider.autoDispose
    .family<MatchLineupView, MatchLineupArgs>((ref, args) {
      final copy = AppCopy.lineup;
      final event = ref
          .watch(
            matchLineupEventProvider((
              clubId: args.clubId,
              eventId: args.eventId,
            )),
          )
          .value;
      final lineupState = ref.watch(matchLineupControllerProvider(args));
      final members =
          ref.watch(clubMembersProvider(args.clubId)).value ?? const [];
      final membersById = {
        for (final member in members) member.memberId: member,
      };
      final savedCount =
          ref
              .watch(
                savedLineupsProvider((
                  clubId: args.clubId,
                  teamId: args.teamId,
                )),
              )
              .value
              ?.length ??
          0;

      if (event == null) {
        return MatchLineupView(
          courtPlayers: const {},
          benchPlayers: const {},
          savedCount: savedCount,
        );
      }

      String initialsOf(String memberId) =>
          membersById[memberId]?.initials ?? copy.unknownMemberInitial;

      String fullNameOf(String memberId) =>
          membersById[memberId]?.fullName.isNotEmpty == true
          ? membersById[memberId]!.fullName
          : copy.unknownMemberInitial;

      ({String firstName, String lastName}) benchNameOf(String memberId) {
        final member = membersById[memberId];
        return benchDisplayNameParts(
          firstName: member?.firstName,
          lastName: member?.lastName,
          displayName: member?.displayName,
          fallbackFirstName: copy.unknownMemberInitial,
        );
      }

      final courtPlayers = <String, LineupCourtPlayer>{
        for (final memberId in {
          ...lineupState.slots.memberIds,
          ...event.teamMemberIds,
        })
          memberId: LineupCourtPlayer(
            initials: initialsOf(memberId),
            firstName:
                membersById[memberId]?.preferredFirstName ??
                copy.unknownMemberInitial,
            fullName: fullNameOf(memberId),
            status: lineupPlayerStatus(event, memberId),
          ),
      };
      final benchPlayers = <String, LineupBenchPlayer>{
        for (final memberId in event.teamMemberIds)
          if (!event.excludedMemberIds.contains(memberId))
            memberId: LineupBenchPlayer(
              memberId: memberId,
              initials: initialsOf(memberId),
              firstName: benchNameOf(memberId).firstName,
              lastName: benchNameOf(memberId).lastName,
              fullName: fullNameOf(memberId),
              status: lineupPlayerStatus(event, memberId),
            ),
      };

      return MatchLineupView(
        courtPlayers: courtPlayers,
        benchPlayers: benchPlayers,
        savedCount: savedCount,
      );
    });

/// Tuiles de la feuille « compos enregistrées » (avatars + warnings précalculés).
final savedLineupTilesProvider = Provider.autoDispose
    .family<List<SavedLineupTileData>, MatchLineupArgs>((ref, args) {
      final event = ref
          .watch(
            matchLineupEventProvider((
              clubId: args.clubId,
              eventId: args.eventId,
            )),
          )
          .value;
      final lineups =
          ref
              .watch(
                savedLineupsProvider((
                  clubId: args.clubId,
                  teamId: args.teamId,
                )),
              )
              .value ??
          const [];
      if (event == null) return const [];
      final members =
          ref.watch(clubMembersProvider(args.clubId)).value ?? const [];
      final membersById = {
        for (final member in members) member.memberId: member,
      };
      return [
        for (final lineup in lineups)
          buildSavedLineupTileData(
            lineup: lineup,
            event: event,
            membersById: membersById,
          ),
      ];
    });
