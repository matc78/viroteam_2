import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/features/lineup/providers/match_lineup_providers.dart';
import 'package:viro_team_v2/features/training/providers/training_providers.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/match_lineup.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/services/lineup/lineup_formations.dart';
import 'package:viro_team_v2/services/lineup/lineup_logic.dart';
import 'package:viro_team_v2/services/lineup/match_lineup_service.dart';

/// Contrôleur de la compo : ma compo (sélection, placement, chargement,
/// soumission) et l'onglet de coach consulté.
class MatchLineupController extends Notifier<MatchLineupState> {
  /// Crée le contrôleur pour [args] (club, événement, équipe).
  MatchLineupController(this.args);

  /// Identifiants du match et de l'équipe.
  final MatchLineupArgs args;

  ClubEvent? _event;
  bool _initializedFromProposal = false;

  MatchLineupApi get _service => ref.read(matchLineupServiceProvider);

  String? get _uid => ref.read(trainingAuthUidProvider);

  @override
  MatchLineupState build() {
    final eventRef = (clubId: args.clubId, eventId: args.eventId);
    // Lecture seule (pas de watch) : un watch rejouerait build() à chaque
    // RSVP et réinitialiserait les slots (Review Focus 2).
    _event = ref.read(matchLineupEventProvider(eventRef)).asData?.value;
    ref.listen<AsyncValue<ClubEvent?>>(matchLineupEventProvider(eventRef), (
      _,
      next,
    ) {
      _event = next.asData?.value;
    }, fireImmediately: true);

    // Ma proposition déjà connue (cas normal : l'écran attend la 1ʳᵉ valeur
    // des propositions avant de lire le contrôleur) : état initial direct.
    // `state` ne peut pas être lu pendant build(), d'où pas de
    // fireImmediately ci-dessous.
    var initial = const MatchLineupState();
    final proposals = ref.read(matchLineupProposalsProvider(args));
    if (proposals.hasValue) {
      _initializedFromProposal = true;
      initial = _stateFromProposal(_mine(proposals.requireValue)) ?? initial;
    }

    ref.listen<AsyncValue<List<MatchLineup>>>(
      matchLineupProposalsProvider(args),
      (_, next) {
        if (_initializedFromProposal) return;
        if (!next.hasValue) return;
        _initializedFromProposal = true;
        // Placements déjà faits avant la 1ʳᵉ valeur : ne pas écraser.
        if (state.dirty) return;
        final restored = _stateFromProposal(_mine(next.requireValue));
        if (restored != null) state = restored;
      },
    );

    return initial;
  }

  /// Ma proposition parmi [proposals], ou `null`.
  MatchLineup? _mine(List<MatchLineup> proposals) {
    final uid = _uid;
    for (final proposal in proposals) {
      if (proposal.coachUid == uid) return proposal;
    }
    return null;
  }

  /// État restauré depuis [proposal], `null` s'il n'y en a pas.
  MatchLineupState? _stateFromProposal(MatchLineup? proposal) {
    if (proposal == null) return null;
    return MatchLineupState(
      slots: proposal.slots,
      sourceLineupId: proposal.sourceLineupId,
      sourceLineupName: proposal.sourceLineupName,
    );
  }

  /// Affiche l'onglet du coach [coachUid] ; [isMe] revient sur mon onglet.
  void showCoach(String coachUid, {required bool isMe}) {
    state = isMe
        ? state.copyWith(clearViewedCoach: true)
        : state.copyWith(viewedCoachUid: coachUid, clearSelection: true);
  }

  /// Reprend [proposal] d'un collègue comme point de départ de ma compo,
  /// filtrée sur les convoqués, et revient sur mon onglet. Retourne le
  /// nombre de cases laissées vides.
  int adopt(MatchLineup proposal, ClubEvent event) {
    final loaded = loadSavedLineup(
      SavedLineup(
        id: proposal.coachUid,
        name: '',
        nameKey: '',
        slots: proposal.slots,
      ),
      event,
    );
    state = MatchLineupState(
      slots: loaded.slots,
      sourceLineupId: proposal.sourceLineupId,
      sourceLineupName: proposal.sourceLineupName,
      dirty: true,
    );
    return loaded.emptied;
  }

  /// Vide le terrain (titulaires et libéro) en gardant la formation : ma
  /// compo devient modifiée, sans source ; rien n'est soumis.
  void clear() {
    if (state.slots.isEmpty) return;
    state = MatchLineupState(
      slots: LineupSlots(formationId: state.slots.formationId),
      dirty: true,
    );
  }

  /// Passe ma compo en [formation] : chacun garde son numéro de case, ceux
  /// dont la case disparaît retournent au banc. Retourne leur nombre.
  int setFormation(LineupFormation formation) {
    final current = state.slots.formationId;
    if (current == formation.id) return 0;
    final applied = applyLineupFormation(
      state.slots,
      formationId: formation.id,
      slotCount: formation.slotCount,
    );
    state = state.copyWith(
      slots: applied.slots,
      clearSelection: true,
      dirty: true,
    );
    return applied.benched;
  }

  /// Le remplaçant [benchMemberId] prend la place du titulaire [starterId],
  /// qui retourne au banc (titulaire déposé sur un remplaçant).
  void swapWithStarter(String benchMemberId, String starterId) {
    final spot = lineupSpotOf(state.slots, starterId);
    if (spot == null) return;
    drop(benchMemberId, spot);
  }

  /// Sélectionne / désélectionne [memberId] ; un absent encore au banc
  /// n'est pas sélectionnable.
  ///
  /// Avec un joueur déjà sélectionné, si l'un des deux est titulaire, ils
  /// échangent leurs places (un remplaçant prend la place du titulaire, qui
  /// retourne au banc) ; deux remplaçants → la sélection change.
  void tapPlayer(String memberId) {
    final selectedId = state.selectedId;
    if (selectedId == memberId) {
      state = state.copyWith(clearSelection: true);
      return;
    }
    final tappedSpot = lineupSpotOf(state.slots, memberId);
    final event = _event;
    if (event != null) {
      final absent =
          lineupPlayerStatus(event, memberId) == LineupPlayerStatus.absent;
      if (absent && tappedSpot == null) return;
    }
    if (selectedId != null) {
      if (tappedSpot != null) {
        _place(selectedId, tappedSpot);
        return;
      }
      final selectedSpot = lineupSpotOf(state.slots, selectedId);
      if (selectedSpot != null) {
        _place(memberId, selectedSpot);
        return;
      }
    }
    state = state.copyWith(selectedId: memberId);
  }

  /// Remet le titulaire sélectionné sur le banc (sans effet sinon).
  void benchSelected() {
    final selectedId = state.selectedId;
    if (selectedId == null) return;
    if (lineupSpotOf(state.slots, selectedId) == null) return;
    _place(selectedId, const BenchSpot());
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

  /// Soumet ma compo (y compris vide) : visible des autres coachs.
  Future<void> submit() async {
    if (state.submitting) return;
    final uid = _uid;
    if (uid == null) return;
    state = state.copyWith(submitting: true);
    try {
      await _service.submitProposal(
        clubId: args.clubId,
        eventId: args.eventId,
        teamId: args.teamId,
        uid: uid,
        slots: state.slots,
        sourceLineupId: state.sourceLineupId,
        sourceLineupName: state.sourceLineupName,
      );
      state = state.copyWith(dirty: false, submitting: false);
    } catch (_) {
      state = state.copyWith(submitting: false);
      rethrow;
    }
  }

  /// Enregistre ma compo sous [name] dans la bibliothèque d'équipe.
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
