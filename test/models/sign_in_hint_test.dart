import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/models/sign_in_hint.dart';

void main() {
  group('SignInHint.maskedEmail', () {
    String? masked(String? email) =>
        SignInHint(method: SignInMethod.google, email: email).maskedEmail;

    test('garde les deux premiers caractères d’une adresse longue', () {
      expect(masked('chiloudu78@gmail.com'), 'ch•••@gmail.com');
    });

    test('garde un seul caractère d’une partie locale courte', () {
      expect(masked('ab@x.fr'), 'a•••@x.fr');
      expect(masked('a@x.fr'), 'a•••@x.fr');
    });

    test('n’affiche pas une adresse relais Apple', () {
      expect(masked('abc@privaterelay.appleid.com'), isNull);
      expect(masked('abc@PrivateRelay.AppleId.com'), isNull);
    });

    test('renvoie null sans e-mail', () {
      expect(masked(null), isNull);
      expect(masked(''), isNull);
    });
  });

  group('SignInHint.fromProviders', () {
    test('préfère Google sur un compte lié Google + mot de passe', () {
      final hint = SignInHint.fromProviders(
        providerIds: ['password', 'google.com'],
        email: 'a@b.fr',
      );
      expect(hint?.method, SignInMethod.google);
    });

    test('reconnaît Apple et le mot de passe', () {
      expect(
        SignInHint.fromProviders(providerIds: ['apple.com'])?.method,
        SignInMethod.apple,
      );
      expect(
        SignInHint.fromProviders(providerIds: ['password'])?.method,
        SignInMethod.password,
      );
    });

    test('renvoie null pour un fournisseur inconnu ou absent', () {
      expect(SignInHint.fromProviders(providerIds: ['phone']), isNull);
      expect(SignInHint.fromProviders(providerIds: []), isNull);
    });

    test('normalise l’e-mail (trim + minuscules)', () {
      final hint = SignInHint.fromProviders(
        providerIds: ['password'],
        email: '  A.B@X.fr ',
      );
      expect(hint?.email, 'a.b@x.fr');
    });
  });

  group('SignInHint JSON', () {
    test('aller-retour toJson / fromJson', () {
      const hint = SignInHint(method: SignInMethod.apple, email: 'a@b.fr');
      expect(SignInHint.fromJson(hint.toJson()), hint);
    });

    test('rejette une méthode inconnue ou une valeur illisible', () {
      expect(SignInHint.fromJson({'method': 'fax'}), isNull);
      expect(SignInHint.fromJson('n importe quoi'), isNull);
      expect(SignInHint.fromJson(null), isNull);
    });
  });
}
