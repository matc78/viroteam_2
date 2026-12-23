import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:viro_team_v2/config/viro_haptics.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/guide/providers/club_launch_guides_provider.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/guide/services/club_guide_analytics.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/club_guide_progress.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/services/federation/federation_provider.dart';
import 'package:viro_team_v2/services/guide/club_guide_flow.dart';
import 'package:viro_team_v2/features/teams/utils/sort_manage_teams.dart';
import 'package:viro_team_v2/features/teams/utils/team_category_groups.dart';

export 'package:viro_team_v2/features/guide/providers/club_guide_anchors.dart';
export 'package:viro_team_v2/services/guide/club_guide_flow.dart';

/// Actions réelles signalées par les écrans pendant le guide (no-op hors
/// guide ou hors de l'étape attendue).
enum ClubGuideAction {
  teamCreated,
  teamCodeGenerated,
  exampleEventCreated,
  exampleEventCanceled,
  exampleEventDeleted,
  federationLinked,
}

/// Session de guide en cours pour un club.
class ClubGuideSession {
  const ClubGuideSession({
    required this.clubId,
    required this.steps,
    required this.step,
    required this.startedAt,
    this.clubName = '',
    this.detailSeen = false,
    this.teamId,
    this.exampleEvent,
    this.replay = false,
    this.actionDone = false,
    this.teamExplanatory = false,
    this.federationExplanatory = false,
  });

  final String clubId;
  final List<ClubGuideStep> steps;
  final ClubGuideStep step;
  final DateTime startedAt;

  /// Nom du club du guide, rappelé dans chaque bulle (comptes multi-clubs).
  final String clubName;

  /// Étape « annuler » : la fiche de l'exemple a été présentée, le guide
  /// montre maintenant le bouton Annuler.
  final bool detailSeen;

  /// Équipe du guide (créée, ou première équipe au rejeu).
  final String? teamId;

  /// Événement d'exemple créé pendant le guide.
  final ClubEvent? exampleEvent;
  final bool replay;

  /// Action de l'étape faite, bulle de suite affichée (code d'équipe).
  final bool actionDone;

  /// Étape équipe en simple repère (rejeu, équipes existantes).
  final bool teamExplanatory;

  /// Étape fédé en simple repère (équipe déjà liée).
  final bool federationExplanatory;

  /// Rang de l'étape (1-based) pour la progression.
  int get stepIndex => steps.indexOf(step) + 1;

  /// Nombre d'étapes affichées.
  int get stepCount => steps.length;

  /// `true` si l'étape avance par « Suivant » plutôt que par une action.
  bool get isExplanatory => switch (step) {
    ClubGuideStep.home || ClubGuideStep.done => true,
    ClubGuideStep.team => teamExplanatory,
    ClubGuideStep.teamCode => actionDone,
    ClubGuideStep.cancelEvent => !detailSeen,
    // Lien de poule pas sous la main : « Suivant » sans lier.
    ClubGuideStep.federation => true,
    _ => false,
  };

  /// `true` si la cible est seulement à lire : la toucher ouvrirait une page
  /// hors du parcours.
  bool get isReadOnly => switch (step) {
    ClubGuideStep.home => true,
    ClubGuideStep.cancelEvent => !detailSeen,
    ClubGuideStep.federation => federationExplanatory,
    _ => false,
  };

  /// Copie avec les champs donnés ; [clearExample] retire l'exemple.
  ClubGuideSession copyWith({
    ClubGuideStep? step,
    bool? detailSeen,
    String? teamId,
    ClubEvent? exampleEvent,
    bool clearExample = false,
    bool? actionDone,
    bool? teamExplanatory,
    bool? federationExplanatory,
  }) => ClubGuideSession(
    clubId: clubId,
    steps: steps,
    step: step ?? this.step,
    startedAt: startedAt,
    clubName: clubName,
    detailSeen: detailSeen ?? this.detailSeen,
    teamId: teamId ?? this.teamId,
    exampleEvent: clearExample ? null : exampleEvent ?? this.exampleEvent,
    replay: replay,
    actionDone: actionDone ?? this.actionDone,
    teamExplanatory: teamExplanatory ?? this.teamExplanatory,
    federationExplanatory: federationExplanatory ?? this.federationExplanatory,
  );
}

/// Pilote le guide de lancement : étapes, persistance, analytics, exemple.
class ClubGuideController extends Notifier<ClubGuideSession?> {
  @override
  ClubGuideSession? build() {
    // Déconnexion ou changement de compte : le guide se ferme.
    ref.listen(authUidProvider, (previous, next) {
      if (previous != next) state = null;
    });
    // Garde l'avancement à jour pendant le guide (lu à l'enregistrement).
    ref.listen(clubLaunchGuidesProvider, (_, _) {});
    return null;
  }

  ClubGuideAnalytics get _analytics => ref.read(clubGuideAnalyticsProvider);

  /// Démarre (ou reprend) le guide pour [clubId] ; [replay] depuis l'entrée
  /// « Rejouer le guide ».
  Future<void> start({required String clubId, required bool replay}) async {
    final club = await _readOnce(clubProvider(clubId).future);
    final teams = await _readOnce(clubTeamsProvider(clubId).future);
    final existing = (await _readOnce(clubLaunchGuidesProvider.future))[clubId];

    final federationAvailable =
        FederationProvider.forSport(club?.sport) != null ||
        teams.any((team) => team.federation != null);
    final steps = clubGuideSteps(federationAvailable: federationAvailable);

    var step = ClubGuideStep.home;
    // Équipe en tête de la liste « Gérer » (même tri que l'écran) : c'est
    // sa carte que le guide déplie, elle doit être à l'écran.
    final uid = ref.read(authUidProvider);
    final shownFirst = club == null
        ? teams.firstOrNull
        : buildTeamCategoryGroups(
            uid == null ? teams : sortManageTeams(teams, uid),
            sport: club.sport,
          ).expand((group) => group.teams).firstOrNull;
    String? teamId = shownFirst?.id;
    final resumable =
        !replay &&
        existing != null &&
        (existing.status == ClubGuideStatus.inProgress ||
            existing.status == ClubGuideStatus.skipped) &&
        steps.contains(existing.step);
    if (resumable) {
      step = existing.step;
      // Équipe supprimée depuis : on repart de la première affichée.
      if (teams.any((team) => team.id == existing.teamId)) {
        teamId = existing.teamId;
      }
      if (teamId == null && clubGuideStepNeedsTeam(step)) {
        step = ClubGuideStep.team;
      }
    }

    final team = teams.where((t) => t.id == teamId).firstOrNull;
    state = ClubGuideSession(
      clubId: clubId,
      steps: steps,
      step: step,
      startedAt: DateTime.now(),
      clubName: club?.name ?? '',
      teamId: teamId,
      replay: replay,
      teamExplanatory: isTeamStepAChoice(existingTeamCount: teams.length),
      federationExplanatory: isFederationStepExplanatory(
        teamAlreadyLinked: team?.federation != null,
      ),
    );
    if (step == ClubGuideStep.cancelEvent ||
        step == ClubGuideStep.deleteEvent) {
      await _loadExample();
      // Exemple supprimé à la sortie (ou purgé) : on le recrée.
      if (state?.exampleEvent == null) {
        state = state?.copyWith(step: ClubGuideStep.event);
      }
    }
    _analytics.started(replay: replay);
    await _enter(state!.step);
  }

  /// Signale une action réelle faite sur un écran (ignorée hors étape).
  Future<void> reportAction(ClubGuideAction action, {String? teamId}) async {
    final session = state;
    if (session == null) return;
    // Exemple supprimé sans l'avoir annulé : plus rien à montrer dessus.
    final deletedEarly =
        action == ClubGuideAction.exampleEventDeleted &&
        session.step == ClubGuideStep.cancelEvent;
    if (!deletedEarly && _expectedAction(session.step) != action) return;
    switch (action) {
      case ClubGuideAction.teamCreated:
        state = session.copyWith(teamId: teamId, teamExplanatory: false);
        await _advance();
      case ClubGuideAction.teamCodeGenerated:
        if (session.actionDone) return;
        state = session.copyWith(actionDone: true);
        _analytics.stepCompleted(session.step);
        ViroHaptics.selection();
      case ClubGuideAction.exampleEventCreated:
      case ClubGuideAction.exampleEventCanceled:
        await _loadExample();
        await _advance();
      case ClubGuideAction.exampleEventDeleted:
        state = state?.copyWith(clearExample: true);
        await _advance();
      case ClubGuideAction.federationLinked:
        await _advance();
    }
  }

  /// Bouton de bulle : étape explicative suivante, bouton Annuler après la
  /// présentation de la fiche, ou fin du guide.
  Future<void> next() async {
    final session = state;
    if (session == null) return;
    if (session.step == ClubGuideStep.cancelEvent && !session.detailSeen) {
      state = session.copyWith(detailSeen: true);
      ViroHaptics.selection();
      return;
    }
    if (session.step == ClubGuideStep.done) {
      await _finish();
      return;
    }
    if (session.step == ClubGuideStep.teamCode && session.actionDone) {
      await _goTo(nextClubGuideStep(session.step, session.steps));
      return;
    }
    if (session.isExplanatory) await _advance();
  }

  /// Passe l'étape courante ([reason] : choix de l'utilisateur par défaut).
  Future<void> skipStep({
    ClubGuideSkipReason reason = ClubGuideSkipReason.user,
  }) async {
    final session = state;
    if (session == null) return;
    if (session.step == ClubGuideStep.done) {
      await _finish();
      return;
    }
    _analytics.stepSkipped(session.step, reason);
    await _goTo(nextClubGuideStep(session.step, session.steps));
  }

  /// Quitte le guide : supprime l'exemple éventuel, garde l'étape pour une
  /// reprise (rappel sur l'accueil).
  Future<void> exit() async {
    final session = state;
    if (session == null) return;
    _analytics.exited(session.step);
    state = null;
    await _deleteExample(session.clubId);
    await _save(session, ClubGuideStatus.inProgress);
  }

  /// « Plus tard » sur la proposition : statut `skipped`, rappel affiché.
  Future<void> later(String clubId) =>
      _saveStatus(clubId, ClubGuideStatus.skipped);

  /// « Ne plus afficher » sur le rappel.
  Future<void> dismiss(String clubId) =>
      _saveStatus(clubId, ClubGuideStatus.dismissed);

  /// Lit une valeur asynchrone en écoutant le provider le temps de la lecture
  /// (Riverpod 3 met en pause un provider sans écouteur).
  Future<T> _readOnce<T>(ProviderListenable<Future<T>> provider) async {
    final subscription = ref.listen(provider, (_, _) {});
    try {
      return await subscription.read();
    } finally {
      subscription.close();
    }
  }

  ClubGuideAction? _expectedAction(ClubGuideStep step) => switch (step) {
    ClubGuideStep.team => ClubGuideAction.teamCreated,
    ClubGuideStep.teamCode => ClubGuideAction.teamCodeGenerated,
    ClubGuideStep.event => ClubGuideAction.exampleEventCreated,
    ClubGuideStep.cancelEvent => ClubGuideAction.exampleEventCanceled,
    ClubGuideStep.deleteEvent => ClubGuideAction.exampleEventDeleted,
    ClubGuideStep.federation => ClubGuideAction.federationLinked,
    _ => null,
  };

  Future<void> _advance() async {
    final session = state;
    if (session == null) return;
    _analytics.stepCompleted(session.step);
    ViroHaptics.selection();
    await _goTo(nextClubGuideStep(session.step, session.steps));
  }

  Future<void> _goTo(ClubGuideStep? target) async {
    var step = target;
    // Sans exemple en base, annuler / supprimer n'ont rien à montrer ; sans
    // équipe, ni code, ni poule, ni entraînement possibles.
    while (step != null && !_isApplicable(step)) {
      _analytics.stepSkipped(step, ClubGuideSkipReason.notApplicable);
      step = nextClubGuideStep(step, state!.steps);
    }
    if (step == null) {
      await _finish();
      return;
    }
    await _enter(step);
  }

  bool _isApplicable(ClubGuideStep step) => switch (step) {
    ClubGuideStep.cancelEvent ||
    ClubGuideStep.deleteEvent => state?.exampleEvent != null,
    _ => !clubGuideStepNeedsTeam(step) || state?.teamId != null,
  };

  Future<void> _enter(ClubGuideStep step) async {
    final session = state;
    if (session == null) return;
    state = session.copyWith(step: step, detailSeen: false, actionDone: false);
    _analytics.stepViewed(step);
    await _save(state!, ClubGuideStatus.inProgress);
  }

  Future<void> _finish() async {
    final session = state;
    if (session == null) return;
    state = null;
    _analytics.completed();
    ViroHaptics.success();
    // Annuler / supprimer passés : l'exemple ne doit pas rester en base.
    await _deleteExample(session.clubId);
    await _save(
      session.copyWith(step: ClubGuideStep.done),
      ClubGuideStatus.completed,
      completedAt: DateTime.now(),
    );
  }

  Future<void> _loadExample() async {
    final session = state;
    final uid = ref.read(authUidProvider);
    if (session == null || uid == null) return;
    final events = ref.read(eventServiceProvider);
    final id = await events.findGuideExampleEventId(
      clubId: session.clubId,
      creatorId: uid,
    );
    final event = id == null
        ? null
        : await events.getEvent(clubId: session.clubId, eventId: id);
    state = state?.copyWith(exampleEvent: event, clearExample: event == null);
  }

  Future<void> _deleteExample(String clubId) async {
    final uid = ref.read(authUidProvider);
    if (uid == null) return;
    final events = ref.read(eventServiceProvider);
    final id = await events.findGuideExampleEventId(
      clubId: clubId,
      creatorId: uid,
    );
    if (id == null) return;
    await events.deleteEvent(clubId: clubId, eventId: id, guideExample: true);
  }

  Future<void> _save(
    ClubGuideSession session,
    ClubGuideStatus status, {
    DateTime? completedAt,
  }) async {
    final uid = ref.read(authUidProvider);
    if (uid == null) return;
    await ref
        .read(clubGuideServiceProvider)
        .saveProgress(
          uid: uid,
          clubId: session.clubId,
          progress: ClubGuideProgress(
            status: status,
            step: session.step,
            teamId: session.teamId,
            startedAt: session.startedAt,
            updatedAt: DateTime.now(),
            completedAt: completedAt,
          ),
        );
  }

  Future<void> _saveStatus(String clubId, ClubGuideStatus status) async {
    final uid = ref.read(authUidProvider);
    if (uid == null) return;
    final previous = ref.read(clubLaunchGuidesProvider).value?[clubId];
    await ref
        .read(clubGuideServiceProvider)
        .saveProgress(
          uid: uid,
          clubId: clubId,
          progress: ClubGuideProgress(
            status: status,
            step: previous?.step ?? ClubGuideStep.home,
            teamId: previous?.teamId,
            startedAt: previous?.startedAt,
            updatedAt: DateTime.now(),
          ),
        );
  }
}

final clubGuideControllerProvider =
    NotifierProvider<ClubGuideController, ClubGuideSession?>(
      ClubGuideController.new,
    );
