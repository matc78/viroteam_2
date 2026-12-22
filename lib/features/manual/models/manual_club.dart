import 'package:viro_team_v2/features/manual/models/manual_requirement.dart';
import 'package:viro_team_v2/models/club.dart';
import 'package:viro_team_v2/models/club_access.dart';

/// Club du compte, avec ce qu'il peut y faire.
typedef ManualClub = ({Club club, ClubAccess access});

/// Clubs où le compte peut utiliser une fiche ; [denial] : cause du refus si
/// aucun.
typedef ManualEntryAccess = ({List<Club> clubs, ManualDenial? denial});
