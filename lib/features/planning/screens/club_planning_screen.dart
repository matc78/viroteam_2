import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/config/viro_haptics.dart';
import 'package:viro_team_v2/config/viro_palette.dart';
import 'package:viro_team_v2/config/routes.dart';
import 'package:viro_team_v2/config/viro_spacing.dart';
import 'package:viro_team_v2/features/auth/providers/auth_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_audience_providers.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/club/providers/guardian_scope_providers.dart';
import 'package:viro_team_v2/features/club/widgets/club_audience_switcher.dart';
import 'package:viro_team_v2/features/planning/providers/planning_providers.dart';
import 'package:viro_team_v2/providers/service_providers.dart';
import 'package:viro_team_v2/features/planning/utils/planning_calendar_range.dart';
import 'package:viro_team_v2/features/planning/utils/planning_event_display.dart';
import 'package:viro_team_v2/features/planning/widgets/club_planning_chrome.dart';
import 'package:viro_team_v2/features/planning/widgets/club_planning_day_states.dart';
import 'package:viro_team_v2/features/planning/widgets/club_planning_event_tile.dart';
import 'package:viro_team_v2/features/planning/widgets/club_planning_month_view.dart';
import 'package:viro_team_v2/features/planning/widgets/club_planning_notices.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_day_picker.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_day_picker_shimmer.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_event_detail_sheet.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_period_header.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_view_mode_switcher.dart';
import 'package:viro_team_v2/features/planning/widgets/planning_week_agenda.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/models/club_event.dart';
import 'package:viro_team_v2/models/club_team.dart';
import 'package:viro_team_v2/utils/calendar_days.dart';
import 'package:viro_team_v2/utils/date_format_fr.dart';
import 'package:viro_team_v2/utils/viro_snackbar.dart';
import 'package:viro_team_v2/utils/club_color.dart';
import 'package:viro_team_v2/widgets/common/viro_refresh_indicator.dart';
import 'package:viro_team_v2/widgets/common/club_accent_theme.dart';
import 'package:viro_team_v2/widgets/common/viro_scaffold.dart';
import 'package:viro_team_v2/copy/app_copy.dart';
import 'package:viro_team_v2/features/club/providers/club_access_providers.dart';

class ClubPlanningScreen extends ConsumerStatefulWidget {
  const ClubPlanningScreen({
    super.key,
    required this.clubId,
    this.initialDate,
    this.focusEventId,
  });

  final String clubId;
  final DateTime? initialDate;

  /// Event à mettre en avant à l’ouverture (tap sur une notif).
  final String? focusEventId;

  @override
  ConsumerState<ClubPlanningScreen> createState() => _ClubPlanningScreenState();
}

class _ClubPlanningScreenState extends ConsumerState<ClubPlanningScreen> {
  final _dayScrollController = ScrollController();
  List<DateTime> _days = [];
  bool _daysReady = false;
  DateTime? _firstEventDate;
  late DateTime _selectedDay;

  /// Event mis en avant ; oublié dès que l’utilisateur change de jour.
  String? _focusEventId;

  /// Vue choisie ; un parent sans fiche reste en vue jour (cf.
  /// [memberClubPlanningRangeEventsProvider]).
  PlanningViewMode _viewMode = PlanningViewMode.day;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final initial = widget.initialDate;
    _selectedDay = initial != null
        ? DateTime(initial.year, initial.month, initial.day)
        : DateTime(now.year, now.month, now.day);
    _focusEventId = widget.focusEventId;
    _initDays();
  }

  Future<void> _initDays() async {
    DateTime? first;
    try {
      final user = await ref.read(viroUserFutureProvider.future);
      final eventService = ref.read(eventServiceProvider);
      if (user != null && user.isGuardianOnlyInClub(widget.clubId)) {
        final teamIds = await loadGuardianChildTeamIds(
          guardianService: ref.read(guardianServiceProvider),
          user: user,
          clubId: widget.clubId,
        );
        first = await eventService.getFirstEventDateForTeams(
          clubId: widget.clubId,
          teamIds: teamIds,
        );
      } else {
        first = await eventService.getFirstEventDate(widget.clubId);
      }
    } catch (_) {
      first = null;
    }
    if (!mounted) return;
    setState(() {
      _firstEventDate = first;
      _days = _buildPickerDays();
      _daysReady = true;
    });
    _scrollPickerToSelectedDay();
  }

  /// Jours du bandeau : du premier événement (ou du jour sélectionné s'il est
  /// antérieur) jusqu'à l'horizon par défaut, étendu au jour sélectionné
  /// s'il est plus loin (atteint via la vue semaine / mois ou un lien daté).
  List<DateTime> _buildPickerDays() {
    final first = _firstEventDate;
    final earliest =
        first == null || _selectedDay.isBefore(first) ? _selectedDay : first;
    final daysAhead = calendarDaysBetween(DateTime.now(), _selectedDay);
    return buildPlanningDays(
      firstEventDate: earliest,
      futureDays: math.max(daysAhead, planningPickerFutureDays),
    );
  }

  void _scrollPickerToSelectedDay() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      scrollPlanningToDay(
        controller: _dayScrollController,
        days: _days,
        day: _selectedDay,
      );
    });
  }

  /// Vue effective : semaine / mois pour tout membre du club (lecture seule
  /// hors gestionnaires) ; un parent sans fiche ne peut pas lire la période
  /// entière (rules) et reste en vue jour.
  PlanningViewMode _effectiveViewMode({required bool canBrowsePeriods}) =>
      canBrowsePeriods ? _viewMode : PlanningViewMode.day;

  ({String clubId, DateTime start, DateTime endExclusive}) _rangeParams(
    PlanningViewMode mode,
  ) {
    final range = planningPeriodRange(mode, _selectedDay);
    return (
      clubId: widget.clubId,
      start: range.start,
      endExclusive: range.endExclusive,
    );
  }

  void _setViewMode(PlanningViewMode mode) {
    if (mode == _viewMode) return;
    setState(() {
      _viewMode = mode;
      if (mode == PlanningViewMode.day && _daysReady) {
        _days = _buildPickerDays();
      }
    });
    if (mode == PlanningViewMode.day) _scrollPickerToSelectedDay();
  }

  /// Passe à la semaine / au mois précédent ([delta] = -1) ou suivant (+1).
  void _shiftPeriod(int delta) {
    setState(() {
      _selectedDay = shiftPlanningAnchor(_viewMode, _selectedDay, delta);
    });
  }

  /// Peut basculer en vue semaine / mois : gestionnaire, membre avec fiche
  /// ou parent sans fiche (lecture limitée aux équipes de l'enfant).
  bool _canBrowsePeriods({required bool canManage}) =>
      canManage ||
      ref.read(clubMemberProvider(widget.clubId)).value != null ||
      ref.read(isGuardianOnlyInClubProvider(widget.clubId));

  /// Source brute de la période affichée (club entier, ou équipes de
  /// l'enfant pour un parent sans fiche).
  StreamProvider<List<ClubEvent>> _rangeSource(
    PlanningViewMode mode,
  ) {
    final params = _rangeParams(mode);
    return ref.read(isGuardianOnlyInClubProvider(widget.clubId))
        ? guardianClubPlanningRangeEventsProvider(params)
        : clubPlanningRangeEventsProvider(params);
  }

  /// Relance le stream du planning affiché (jour ou période).
  void _invalidateEvents({required bool canManage}) {
    final mode = _effectiveViewMode(
      canBrowsePeriods: _canBrowsePeriods(canManage: canManage),
    );
    final dayParams = (clubId: widget.clubId, day: _selectedDay);
    if (mode != PlanningViewMode.day) {
      ref.invalidate(_rangeSource(mode));
    } else if (canManage) {
      ref.invalidate(clubPlanningEventsProvider(dayParams));
    } else {
      ref.invalidate(memberClubUpcomingPlanningEventsProvider(widget.clubId));
    }
  }

  @override
  void dispose() {
    _dayScrollController.dispose();
    super.dispose();
  }

  void _selectDay(DateTime day) {
    setState(() {
      _selectedDay = day;
      _focusEventId = null;
    });
    if (_viewMode == PlanningViewMode.day) {
      scrollPlanningToDay(
        controller: _dayScrollController,
        days: _days,
        day: day,
      );
    }
  }

  /// Recharge le planning sans bloquer indéfiniment sur les StreamProviders.
  Future<void> _refreshPlanning({required bool canManage}) async {
    final clubId = widget.clubId;
    final dayParams = (clubId: clubId, day: _selectedDay);
    final mode = _effectiveViewMode(
      canBrowsePeriods: _canBrowsePeriods(canManage: canManage),
    );

    _invalidateEvents(canManage: canManage);
    ref.invalidate(clubTeamsProvider(clubId));

    ref.invalidate(clubProvider(clubId));
    await ref.read(clubProvider(clubId).future);

    final streamWaits = <Future<Object?>>[
      if (mode != PlanningViewMode.day)
        ref.read(_rangeSource(mode).future)
      else if (canManage)
        ref.read(clubPlanningEventsProvider(dayParams).future)
      else
        ref.read(memberClubUpcomingPlanningEventsProvider(clubId).future),
      ref.read(clubTeamsProvider(clubId).future),
    ];

    try {
      await Future.wait(streamWaits).timeout(const Duration(seconds: 8));
    } on TimeoutException {
      // L’indicateur se ferme quand même ; les streams peuvent rattraper ensuite.
    }

    await _initDays();
  }

  void _showEventSheet(
    ClubEvent event,
    Map<String, ClubTeam> teamsById, {
    required bool canManage,
  }) {
    PlanningEventDetailSheet.show(
      context: context,
      clubId: widget.clubId,
      event: event,
      teamLabel: PlanningEventDisplay.teamLabel(event, teamsById),
      excludeCoachUids:
          PlanningEventDisplay.coachUidsToExclude(event, teamsById),
      onCanceled: () {},
      // Planning du club : cible Moi | enfant sélectionnée (comme _setRsvp).
      rsvpAudience: RsvpAudience.selectedAudience,
      onRsvpUpdated: () => _invalidateEvents(canManage: canManage),
    );
  }

  /// Met à jour le RSVP de la cible sélectionnée (soi ou enfant) sur [event],
  /// puis recharge le jour.
  Future<void> _setRsvp(
    ClubEvent event,
    RsvpStatus status, {
    required bool canManage,
  }) async {
    final rsvpTarget = await ref.read(rsvpTargetProvider(widget.clubId).future);
    if (rsvpTarget == null) return;

    final eventService = ref.read(eventServiceProvider);

    void invalidateDay() => _invalidateEvents(canManage: canManage);

    try {
      await eventService.updateRsvp(
        clubId: event.clubId,
        eventId: event.id,
        uid: rsvpTarget.memberId,
        status: status,
        event: event,
        viaCallable: rsvpTarget.viaCallable,
      );
      invalidateDay();
    } catch (_) {
      invalidateDay();
      if (mounted) {
        ViroHaptics.error();
        ViroSnackBar.show(context, AppCopy.planning.rsvpFailed);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final clubId = widget.clubId;
    final member = ref.watch(clubMemberProvider(clubId)).value;
    final club = ref.watch(clubProvider(clubId)).value;
    final target = ref.watch(selectedClubAudienceProvider(clubId));
    final isChildView = target?.isChild == true;
    // Vue gestion (tous les événements + création) : droit planning, ou
    // coach d'équipe avec le réglage `canCreateEvents`.
    final canManage =
        !isChildView && ref.watch(clubAccessProvider(clubId)).canCreateEvents;
    final canBrowsePeriods = canManage ||
        member != null ||
        ref.watch(isGuardianOnlyInClubProvider(clubId));
    final viewMode = _effectiveViewMode(canBrowsePeriods: canBrowsePeriods);
    final dayParams = (clubId: clubId, day: _selectedDay);
    final eventsAsync = switch (viewMode) {
      PlanningViewMode.day => canManage
          ? ref.watch(clubPlanningEventsProvider(dayParams))
          : ref.watch(memberClubPlanningEventsProvider(dayParams)),
      _ => canManage
          ? ref.watch(clubPlanningRangeEventsProvider(_rangeParams(viewMode)))
          : ref.watch(
              memberClubPlanningRangeEventsProvider(_rangeParams(viewMode)),
            ),
    };
    // Vue jour vide côté membre : raccourci vers le prochain jour chargé.
    final nextEventDay = !canManage && viewMode == PlanningViewMode.day
        ? ref.watch(
            memberClubNextEventDayProvider(
              (clubId: clubId, after: _selectedDay),
            ),
          )
        : null;
    final teamsAsync = ref.watch(clubTeamsProvider(clubId));

    final clubBrandColors = club != null
        ? resolveClubBrandColors(
            brandColorHex: club.brandColorHex,
            clubId: clubId,
          )
        : null;
    final clubColor = clubBrandColors?.primary;
    final palette = context.viroPalette;
    final clubColorSecondary = clubBrandColors?.secondary;

    final teamsById = teamsAsync.value?.fold<Map<String, ClubTeam>>(
          {},
          (map, t) => map..[t.id] = t,
        ) ??
        {};

    final memberAccent = ref.watch(clubMemberAccentProvider(clubId));

    Widget buildEventTile(ClubEvent event) {
      return ClubPlanningEventTile(
        clubId: clubId,
        event: event,
        teamsById: teamsById,
        clubColor: clubColor,
        clubColorSecondary: clubColorSecondary,
        focusEventId: _focusEventId,
        onOpenSheet: (event) =>
            _showEventSheet(event, teamsById, canManage: canManage),
        onRsvp: (event, status) => _setRsvp(event, status, canManage: canManage),
      );
    }

    return ClubAccentTheme(
      accentColor: memberAccent,
      child: ViroScaffold(
      fallbackRoute: AppRoutes.clubDetailPath(clubId),
      appBar: ClubPlanningAppBar(clubId: clubId),
      floatingActionButton: ClubPlanningFab(
        clubId: clubId,
        selectedDay: _selectedDay,
        canManage: canManage,
        onSelectDay: _selectDay,
        clubColor: clubColor,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClubAudienceSwitcher(clubId: clubId),
          const SizedBox(height: ViroSpacing.sm),
          ClubPlanningNotices(clubId: clubId),
          if (canBrowsePeriods) ...[
            PlanningViewModeSwitcher(
              mode: viewMode,
              onChanged: _setViewMode,
            ),
            const SizedBox(height: ViroSpacing.sm),
          ],
          if (viewMode != PlanningViewMode.day)
            _buildPeriodHeader(viewMode)
          else if (!_daysReady)
            const PlanningDayPickerShimmer()
          else if (_days.isNotEmpty)
            PlanningDayPicker(
              days: _days,
              selectedDay: _selectedDay,
              scrollController: _dayScrollController,
              onDaySelected: _selectDay,
              clubId: clubId,
              useManagerView: canManage,
              todayBorderColor: clubColor,
              selectedDayColor: clubColor,
            ),
          Divider(height: 1, color: palette.border),
          Expanded(
            child: ViroRefreshIndicator(
              onRefresh: () => _refreshPlanning(canManage: canManage),
              child: switch (viewMode) {
                PlanningViewMode.month => ClubPlanningMonthView(
                    eventsAsync: eventsAsync,
                    selectedDay: _selectedDay,
                    buildEventTile: buildEventTile,
                    accentColor: clubColor,
                    canManage: canManage,
                    onSelectDay: _selectDay,
                    onRetry: () => _invalidateEvents(canManage: canManage),
                  ),
                PlanningViewMode.week => eventsAsync.when(
                    loading: () => const ClubPlanningLoadingList(),
                    error: (_, _) => ClubPlanningErrorList(
                        onRetry: () => _invalidateEvents(canManage: canManage)),
                    data: (events) => PlanningWeekAgenda(
                      weekStart: planningStartOfWeek(_selectedDay),
                      events: events,
                      eventTileBuilder: buildEventTile,
                      physics: ViroRefreshIndicator.scrollPhysics,
                      accentColor: clubColor,
                    ),
                  ),
                PlanningViewMode.day => eventsAsync.when(
                    loading: () => const ClubPlanningLoadingList(),
                    error: (_, _) => ClubPlanningErrorList(
                        onRetry: () => _invalidateEvents(canManage: canManage)),
                    data: (events) => events.isEmpty
                        ? ClubPlanningEmptyDayList(
                            message: canManage
                                ? AppCopy.planning.emptyDayAdmin
                                : AppCopy.planning.emptyDay,
                            nextEventDay: nextEventDay,
                            onSelectDay: _selectDay,
                          )
                        : ListView.separated(
                            physics: ViroRefreshIndicator.scrollPhysics,
                            padding: const EdgeInsets.fromLTRB(
                              ViroSpacing.screenHorizontal,
                              ViroSpacing.md,
                              ViroSpacing.screenHorizontal,
                              ViroSpacing.xl,
                            ),
                            itemCount: events.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: ViroSpacing.sm),
                            itemBuilder: (_, index) =>
                                buildEventTile(events[index]),
                          ),
                  ),
              },
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildPeriodHeader(PlanningViewMode mode) {
    final isWeek = mode == PlanningViewMode.week;
    return PlanningPeriodHeader(
      label: isWeek
          ? formatPlanningWeekRange(planningStartOfWeek(_selectedDay))
          : formatPlanningMonth(_selectedDay),
      previousTooltip: isWeek
          ? AppCopy.planning.previousWeekTooltip
          : AppCopy.planning.previousMonthTooltip,
      nextTooltip: isWeek
          ? AppCopy.planning.nextWeekTooltip
          : AppCopy.planning.nextMonthTooltip,
      onPrevious: () => _shiftPeriod(-1),
      onNext: () => _shiftPeriod(1),
    );
  }
}
