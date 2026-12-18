import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:viro_team_v2/features/club/providers/club_detail_providers.dart';
import 'package:viro_team_v2/features/teams/providers/team_providers.dart';
import 'package:viro_team_v2/utils/youth_team_category.dart';

/// `true` si le compte connecté a au moins une équipe de moins de 15 ans
/// dans [clubId] : condition de « Mon parent » (carte et entrée du menu).
/// `null` tant que ses équipes ou le club chargent.
final myHasUnder15TeamProvider = Provider.family<bool?, String>((ref, clubId) {
  final teams = ref.watch(myTeamsProvider(clubId)).value;
  final club = ref.watch(clubProvider(clubId)).value;
  if (teams == null || club == null) return null;
  return memberHasUnder15Team(teams: teams, sport: club.sport);
});
