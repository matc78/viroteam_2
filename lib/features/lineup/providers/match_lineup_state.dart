import 'package:viro_team_v2/features/lineup/widgets/lineup_bench.dart';
import 'package:viro_team_v2/features/lineup/widgets/lineup_court.dart';
import 'package:viro_team_v2/models/match_lineup.dart';
import 'package:viro_team_v2/services/lineup/lineup_formations.dart';
import 'package:viro_team_v2/widgets/common/viro_avatar_stack.dart';

/// Identifiants club / match / équipe pour le contrôleur de compo.
typedef MatchLineupArgs = ({String clubId, String eventId, String teamId});

/// État de l'écran de compo : ma compo en cours (slots, sélection, source,
/// dirty) et l'onglet de coach consulté.
class MatchLineupState {
  const MatchLineupState({
    this.slots = LineupSlots.empty,
    this.selectedId,
    this.sourceLineupName,
    this.sourceLineupId,
    this.dirty = false,
    this.submitting = false,
    this.viewedCoachUid,
  });

  /// Placement de ma compo (zones + libéro).
  final LineupSlots slots;

  /// Joueur surligné en attente d'un tap sur une case, ou `null`.
  final String? selectedId;

  /// Nom de la compo enregistrée dont on est parti, si applicable.
  final String? sourceLineupName;

  /// Id de la compo enregistrée source, si applicable.
  final String? sourceLineupId;

  /// `true` si modifiée depuis le dernier chargement / la dernière soumission.
  final bool dirty;

  /// `true` pendant l'écriture de [MatchLineupController.submit].
  final bool submitting;

  /// Coach dont on consulte l'onglet (lecture seule) ; `null` = mon onglet.
  final String? viewedCoachUid;

  /// Copie avec les champs fournis ([clearSelection] retire la sélection,
  /// [clearViewedCoach] revient sur mon onglet).
  MatchLineupState copyWith({
    LineupSlots? slots,
    String? selectedId,
    String? sourceLineupName,
    String? sourceLineupId,
    bool? dirty,
    bool? submitting,
    String? viewedCoachUid,
    bool clearSelection = false,
    bool clearSource = false,
    bool clearViewedCoach = false,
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
    submitting: submitting ?? this.submitting,
    viewedCoachUid: clearViewedCoach
        ? null
        : (viewedCoachUid ?? this.viewedCoachUid),
  );
}

/// Vue dérivée pour l'écran : jetons terrain / banc + compteur enregistrées.
class MatchLineupView {
  const MatchLineupView({
    required this.courtPlayers,
    required this.benchPlayers,
    required this.savedCount,
  });

  /// Infos d'affichage indexées par memberId (terrain + libéro, toutes
  /// propositions confondues).
  final Map<String, LineupCourtPlayer> courtPlayers;

  /// Convoqués du match (hors exclus), indexés par memberId.
  final Map<String, LineupBenchPlayer> benchPlayers;

  /// Nombre de compos enregistrées de l'équipe.
  final int savedCount;
}

/// Onglet d'un coach de l'équipe au-dessus du terrain.
class MatchLineupCoachTab {
  const MatchLineupCoachTab({
    required this.coachUid,
    required this.label,
    required this.isMe,
    required this.proposal,
  });

  /// Uid du coach (id de sa proposition).
  final String coachUid;

  /// Libellé de l'onglet : « Toi » ou le prénom du coach.
  final String label;

  /// `true` pour l'onglet du coach connecté.
  final bool isMe;

  /// Proposition soumise, `null` si pas encore soumise.
  final MatchLineup? proposal;
}

/// Présentation d'une tuile de la feuille des compos enregistrées.
class SavedLineupTileData {
  const SavedLineupTileData({
    required this.lineup,
    required this.zoneAvatars,
    required this.liberoAvatar,
    required this.warnings,
    this.formation,
  });

  /// Compo source.
  final SavedLineup lineup;

  /// Pastille par zone occupée (1 à 6), face au match courant.
  final Map<int, ViroAvatarStackItem> zoneAvatars;

  /// Pastille du libéro, `null` si la case est vide.
  final ViroAvatarStackItem? liberoAvatar;

  /// Compteurs « non dispo » / « non confirmés ».
  final ({int unavailable, int unconfirmed}) warnings;

  /// Formation résolue (hors volley), pour le mini-terrain à postes.
  final LineupFormation? formation;
}
