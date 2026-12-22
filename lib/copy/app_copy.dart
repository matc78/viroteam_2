/// Catalogue unique des textes UI de l’app (FR).
///
/// Voix : pote de vestiaire (tutoiement). Voir PROJECT_CONVENTIONS §5bis.
/// Usage : `Text(AppCopy.home.quietSubtitle)` — pas de littéraux dans les widgets.
library;

import 'package:viro_team_v2/constants/firestore_fields.dart';
import 'package:viro_team_v2/models/club_permission.dart';
import 'package:viro_team_v2/models/manual_entry_copy.dart';
import 'package:viro_team_v2/models/training_feedback.dart';
import 'package:viro_team_v2/services/federation/federation_provider.dart';
import 'package:viro_team_v2/services/lineup/lineup_formations.dart';

part 'app_copy_common.dart';
part 'app_copy_auth.dart';
part 'app_copy_guide.dart';
part 'app_copy_manual.dart';
part 'app_copy_manual_entries_play.dart';
part 'app_copy_manual_entries_club.dart';
part 'app_copy_home.dart';
part 'app_copy_members.dart';
part 'app_copy_planning.dart';
part 'app_copy_fees.dart';
part 'app_copy_teams.dart';
part 'app_copy_club.dart';
part 'app_copy_clubs.dart';
part 'app_copy_activity.dart';
part 'app_copy_settings.dart';
part 'app_copy_join.dart';
part 'app_copy_announcements.dart';
part 'app_copy_equipment.dart';
part 'app_copy_calendar.dart';
part 'app_copy_club_setup.dart';
part 'app_copy_chat.dart';
part 'app_copy_notifications.dart';
part 'app_copy_app_update.dart';
part 'app_copy_permissions.dart';
part 'app_copy_standings.dart';
part 'app_copy_training.dart';
part 'app_copy_attendance.dart';
part 'app_copy_lineup.dart';
part 'app_copy_club_locker.dart';

/// Point d’entrée des libellés UI.
abstract final class AppCopy {
  static const common = AppCopyCommon();
  static const auth = AppCopyAuth();
  static const home = AppCopyHome();
  static const members = AppCopyMembers();
  static const planning = AppCopyPlanning();
  static const fees = AppCopyFees();
  static const teams = AppCopyTeams();
  static const club = AppCopyClub();
  static const clubs = AppCopyClubs();
  static const activity = AppCopyActivity();
  static const settings = AppCopySettings();
  static const join = AppCopyJoin();
  static const announcements = AppCopyAnnouncements();
  static const equipment = AppCopyEquipment();
  static const calendar = AppCopyCalendar();
  static const clubSetup = AppCopyClubSetup();
  static const chat = AppCopyChat();
  static const notifications = AppCopyNotifications();
  static const appUpdate = AppCopyAppUpdate();
  static const permissions = AppCopyPermissions();
  static const standings = AppCopyStandings();
  static const training = AppCopyTraining();
  static const attendance = AppCopyAttendance();
  static const lineup = AppCopyLineup();
  static const clubLocker = AppCopyClubLocker();
  static const guide = AppCopyGuide();
  static const manual = AppCopyManual();
}
