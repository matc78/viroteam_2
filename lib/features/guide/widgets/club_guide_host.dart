import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_guide.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/guide/utils/club_guide_step_text.dart';
import 'package:viro_team_v2/features/guide/providers/club_guide_controller.dart';
import 'package:viro_team_v2/features/guide/services/club_guide_analytics.dart';
import 'package:viro_team_v2/widgets/guide/viro_guide_overlay.dart';
import 'package:viro_team_v2/widgets/guide/viro_guide_target.dart';

/// Hôte du guide de lancement, posé au-dessus du `Navigator` : cherche la
/// cible de l'étape, y emmène l'admin si besoin et affiche l'overlay. Sans
/// session, ne rend que [child].
class ClubGuideHost extends ConsumerStatefulWidget {
  const ClubGuideHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ClubGuideHost> createState() => _ClubGuideHostState();
}

/// Cible trouvée à l'écran : ancre, élément, route qui la porte et rectangle.
typedef _Found = ({
  String anchorId,
  BuildContext context,
  ModalRoute<dynamic>? route,
  Rect rect,
});

class _ClubGuideHostState extends ConsumerState<ClubGuideHost> {
  final GlobalKey _hostKey = GlobalKey();
  Timer? _poll;

  /// Bulle affichée : trou, et passage visé (`null` = cible de l'étape).
  bool _visible = false;

  /// Écran incliquable tant que la bulle n'est pas là (page à découvrir,
  /// défilement, retour en arrière). Levé quand l'admin est dans la feuille
  /// ou la page ouverte depuis la cible (nouvelle équipe, lien de poule…).
  bool _blocked = true;
  Rect? _hole;
  String? _waypoint;

  /// Ancre montrée (cible ou passage) : certaines ont leur propre texte.
  String? _targetId;

  /// Page dont la bulle a déjà été montrée ; une autre page attend
  /// [ClubGuideTiming.revealDelay] avant sa bulle.
  ModalRoute<dynamic>? _shownRoute;
  ModalRoute<dynamic>? _pendingRoute;
  Duration _revealWait = Duration.zero;

  /// Étape (et sous-état) pour laquelle la navigation de repli a été faite.
  String? _navigatedFor;

  /// Feuille où la bulle de l'étape précédente était montrée : refermée si
  /// elle cache la cible de la nouvelle étape.
  ModalRoute<dynamic>? _previousStepRoute;

  /// Durée sans cible ni passage (comptée en tours de sondage).
  Duration _missingFor = Duration.zero;

  /// Ancre déjà amenée à l'écran (scroll) pour l'étape courante.
  String? _scrolledFor;

  /// Défilement vers la cible en cours : la bulle attend qu'il soit fini.
  bool _scrolling = false;

  /// Retours en arrière déjà faits pour l'étape [_backtrackedFor].
  String? _backtrackedFor;
  int _backtracks = 0;

  @override
  void initState() {
    super.initState();
    ViroGuideAnchors.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    ViroGuideAnchors.instance.removeListener(_refresh);
    _poll?.cancel();
    super.dispose();
  }

  String _stepKey(ClubGuideSession session) =>
      '${session.clubId}:${session.step.name}:${session.detailSeen}:'
      '${session.actionDone}';

  void _ensurePolling(bool active) {
    if (!active) {
      _poll?.cancel();
      _poll = null;
      return;
    }
    _poll ??= Timer.periodic(
      ClubGuideTiming.targetPoll,
      (_) => _refresh(tick: true),
    );
  }

  /// Cherche la cible de l'étape, sinon le passage le plus proche (page par
  /// page) ; sans l'un ni l'autre, navigue en repli puis passe l'étape.
  /// Seul le minuteur ([tick]) fait avancer les délais.
  void _refresh({bool tick = false}) {
    if (!mounted) return;
    final session = ref.read(clubGuideControllerProvider);
    if (session == null) return;
    final key = _stepKey(session);
    final targets = ClubGuideAnchors.forStep(
      session.step,
      detailSeen: session.detailSeen,
      actionDone: session.actionDone,
    );
    var (found, coveredRoute) = _locate(targets);
    var covered = coveredRoute != null;
    var isWaypoint = false;
    ModalRoute<dynamic>? waypointBelow;
    if (found == null && !covered) {
      (found, waypointBelow) = _locate(
        ClubGuideAnchors.waypointsFor(session.step),
      );
      covered = waypointBelow != null;
      isWaypoint = found != null;
    }

    final blocked = coveredRoute == null || session.step == ClubGuideStep.home;
    if (blocked != _blocked) setState(() => _blocked = blocked);

    final staleSheet = _previousStepRoute;
    if (found == null &&
        covered &&
        staleSheet is PopupRoute &&
        staleSheet.isCurrent) {
      // Étape suivante sous la feuille de la précédente (code d'équipe…).
      _previousStepRoute = null;
      _hideBubble();
      staleSheet.navigator?.pop();
      return;
    }

    // Accueil quitté avant sa bulle (club touché tout de suite) : le guide
    // suit l'admin au lieu d'attendre son retour.
    if (session.step == ClubGuideStep.home && found == null && covered) {
      _hideBubble();
      if (!tick) return;
      _missingFor += ClubGuideTiming.targetPoll;
      if (_missingFor >= ClubGuideTiming.fallbackDelay) {
        _missingFor = Duration.zero;
        unawaited(ref.read(clubGuideControllerProvider.notifier).next());
      }
      return;
    }

    // Cible absente et passage sous la page ouverte (ex. planning demandé
    // depuis la page Équipes) : on revient à la page du passage.
    if (found == null && waypointBelow != null) {
      _hideBubble();
      if (!tick) return;
      _missingFor += ClubGuideTiming.targetPoll;
      if (_missingFor >= ClubGuideTiming.fallbackDelay) {
        _missingFor = Duration.zero;
        if (_isGoingInCircles(key)) {
          _skipMissingTarget();
          return;
        }
        final below = waypointBelow;
        below.navigator?.popUntil((route) => identical(route, below));
      }
      return;
    }

    var visible = false;
    if (found != null) {
      _missingFor = Duration.zero;
      visible =
          _revealed(found.route, tick: tick) && _broughtIntoView(found, key);
    } else if (!covered && targets.isNotEmpty && tick) {
      _missingFor += ClubGuideTiming.targetPoll;
      if (_navigatedFor != key) {
        if (_missingFor >= ClubGuideTiming.fallbackDelay) {
          _navigatedFor = key;
          _missingFor = Duration.zero;
          _navigate(session);
        }
      } else if (_missingFor >= ClubGuideTiming.targetTimeout) {
        _missingFor = Duration.zero;
        _skipMissingTarget();
      }
    }

    final hole = visible ? found?.rect : null;
    final waypoint = visible && isWaypoint ? found?.anchorId : null;
    final targetId = visible ? found?.anchorId : null;
    if (visible != _visible ||
        hole != _hole ||
        waypoint != _waypoint ||
        targetId != _targetId) {
      setState(() {
        _visible = visible;
        _hole = hole;
        _waypoint = waypoint;
        _targetId = targetId;
      });
    }
  }

  void _skipMissingTarget() => unawaited(
    ref
        .read(clubGuideControllerProvider.notifier)
        .skipStep(reason: ClubGuideSkipReason.targetMissing),
  );

  /// Compte un retour en arrière de plus pour l'étape [stepKey] ; `true` si
  /// le guide en a déjà trop fait sans trouver sa cible.
  bool _isGoingInCircles(String stepKey) {
    if (_backtrackedFor != stepKey) {
      _backtrackedFor = stepKey;
      _backtracks = 0;
    }
    return ++_backtracks > ClubGuideTiming.maxBacktracks;
  }

  /// Fait défiler une fois [found] à l'écran (cible sous le pli d'une feuille
  /// ou d'une liste) ; `true` quand la bulle peut s'y poser.
  bool _broughtIntoView(_Found found, String stepKey) {
    final scrollKey = '$stepKey:${found.anchorId}';
    if (_scrolledFor != scrollKey) {
      _scrolledFor = scrollKey;
      _scrolling = true;
      unawaited(
        Scrollable.ensureVisible(
          found.context,
          alignment: 0.5,
          duration: ClubGuideTiming.scrollDuration,
          curve: Curves.easeInOut,
        ).whenComplete(() {
          if (_scrolledFor != scrollKey) return;
          _scrolling = false;
          _refresh();
        }),
      );
    }
    return !_scrolling;
  }

  /// Retire la bulle affichée (cible partie sous une autre page).
  void _hideBubble() {
    if (!_visible && _hole == null) return;
    setState(() {
      _visible = false;
      _hole = null;
      _waypoint = null;
      _targetId = null;
    });
  }

  /// `true` si la bulle peut s'afficher sur [route] : page déjà montrée, ou
  /// nouvelle page vue depuis [ClubGuideTiming.revealDelay].
  bool _revealed(ModalRoute<dynamic>? route, {required bool tick}) {
    if (identical(route, _shownRoute)) return true;
    if (!identical(route, _pendingRoute)) {
      _pendingRoute = route;
      _revealWait = Duration.zero;
    }
    if (tick) _revealWait += ClubGuideTiming.targetPoll;
    if (_revealWait < ClubGuideTiming.revealDelay) return false;
    _shownRoute = route;
    return true;
  }

  /// Première ancre de [anchors] affichée sur la page courante, et la page
  /// de la première ancre cachée sous une page ou une feuille ouverte
  /// par-dessus (`null` si aucune).
  (_Found?, ModalRoute<dynamic>?) _locate(List<String> anchors) {
    ModalRoute<dynamic>? covered;
    for (final anchorId in anchors) {
      final targetContext = ViroGuideAnchors.instance
          .keyFor(anchorId)
          ?.currentContext;
      if (targetContext == null || !targetContext.mounted) continue;
      final route = ModalRoute.of(targetContext);
      if (route != null && !route.isCurrent) {
        covered ??= route;
        continue;
      }
      final targetBox = targetContext.findRenderObject();
      final hostBox = _hostKey.currentContext?.findRenderObject();
      if (targetBox is! RenderBox ||
          hostBox is! RenderBox ||
          !targetBox.hasSize ||
          !targetBox.attached) {
        continue;
      }
      final topLeft = hostBox.globalToLocal(
        targetBox.localToGlobal(Offset.zero),
      );
      return (
        (
          anchorId: anchorId,
          context: targetContext,
          route: route,
          rect: topLeft & targetBox.size,
        ),
        covered,
      );
    }
    return (null, covered);
  }

  /// Repli quand ni la cible ni un passage ne sont à l'écran : l'accueil,
  /// la page du club (point de départ des passages), ou le planning sur le
  /// jour de l'exemple pour les étapes « annuler » et « supprimer ».
  void _navigate(ClubGuideSession session) {
    final router = ref.read(goRouterProvider);
    switch (session.step) {
      case ClubGuideStep.home:
        router.go(AppRoutes.home);
      case ClubGuideStep.team:
      case ClubGuideStep.teamCode:
      case ClubGuideStep.federation:
      case ClubGuideStep.event:
        router.go(AppRoutes.clubDetailPath(session.clubId));
      case ClubGuideStep.cancelEvent:
      case ClubGuideStep.deleteEvent:
        final date = session.exampleEvent?.date;
        router.go(
          AppRoutes.clubPlanningPath(
            session.clubId,
            date: date?.toIso8601String().split('T').first,
          ),
        );
      case ClubGuideStep.done:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(clubGuideControllerProvider);
    ref.listen(clubGuideControllerProvider, (previous, next) {
      if (next == null) {
        _navigatedFor = null;
        _missingFor = Duration.zero;
        _shownRoute = null;
        _scrolledFor = null;
        _backtrackedFor = null;
      }
      // Nouvelle étape : l'ancienne cible ne vaut plus, la bulle attend que
      // la nouvelle soit localisée (sinon texte de l'étape N sur la cible N-1).
      if (previous == null ||
          next == null ||
          _stepKey(previous) != _stepKey(next)) {
        _previousStepRoute = _shownRoute;
        _visible = false;
        _blocked = true;
        _hole = null;
        _waypoint = null;
        _missingFor = Duration.zero;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
    });
    _ensurePolling(session != null);

    final overlay = session == null ? null : _overlayFor(session);
    return Stack(
      key: _hostKey,
      children: [
        widget.child,
        if (overlay != null)
          Positioned.fill(child: overlay)
        else if (session != null && _blocked)
          const Positioned.fill(child: AbsorbPointer(child: SizedBox.expand())),
      ],
    );
  }

  Widget? _overlayFor(ClubGuideSession session) {
    final isDone = session.step == ClubGuideStep.done;
    if (!isDone && !_visible) return null;
    final controller = ref.read(clubGuideControllerProvider.notifier);
    final waypoint = isDone ? null : _waypoint;
    final text = waypoint != null
        ? clubGuideWaypointText(waypoint, step: session.step)
        : clubGuideStepText(session, anchorId: _targetId);
    // Passage : on avance en touchant le bouton visé, pas de « Suivant ».
    final explanatory = waypoint == null && session.isExplanatory;
    return ViroGuideOverlay(
      hole: isDone ? null : _hole,
      holeInteractive: waypoint != null || !session.isReadOnly,
      title: text.title,
      body: text.body,
      skipLabel: AppCopy.guide.skipStep,
      exitLabel: AppCopy.guide.exitGuide,
      onSkipStep: () => unawaited(controller.skipStep()),
      onExit: () => unawaited(controller.exit()),
      stepIndex: session.stepIndex,
      stepCount: session.stepCount,
      contextLabel: session.clubName,
      primaryLabel: explanatory
          ? (isDone ? AppCopy.guide.finish : AppCopy.guide.next)
          : null,
      onPrimary: explanatory ? () => unawaited(controller.next()) : null,
    );
  }
}
