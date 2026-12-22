import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/services/user/user_doc_changes.dart';

void main() {
  final base = {
    'displayName': 'Matia',
    'memberClubIds': ['c1', 'c2'],
    'flags': {'chatMessaging': true},
    'createdAt': Timestamp.fromMillisecondsSinceEpoch(1000),
  };

  test('seul le guide change : profil identique (pas de rechargement)', () {
    final withGuide = {
      ...base,
      'guides': {
        'clubLaunch': {
          'c1': {'status': 'in_progress', 'step': 'team'},
        },
      },
    };
    expect(sameUserProfileIgnoringGuides(base, withGuide), isTrue);
  });

  test('un vrai champ change (club, drapeau imbriqué) : profil différent', () {
    expect(
      sameUserProfileIgnoringGuides(base, {
        ...base,
        'memberClubIds': ['c1'],
      }),
      isFalse,
    );
    expect(
      sameUserProfileIgnoringGuides(base, {
        ...base,
        'flags': {'chatMessaging': false},
      }),
      isFalse,
    );
  });

  test('document créé ou supprimé : différent', () {
    expect(sameUserProfileIgnoringGuides(null, base), isFalse);
    expect(sameUserProfileIgnoringGuides(null, null), isTrue);
  });
}
