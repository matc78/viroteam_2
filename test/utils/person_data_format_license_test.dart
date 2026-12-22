import 'package:flutter_test/flutter_test.dart';
import 'package:viro_team_v2/utils/person_data_format.dart';

void main() {
  test('accepte les tirets entre lettres et chiffres d\'une licence', () {
    expect(licenseError('LIC-78072'), isNull);
    expect(formatLicense('lic-001'), 'LIC-001');
  });

  test('refuse les tirets en bord, doublés, et les espaces', () {
    expect(licenseError('-AB12'), isNotNull);
    expect(licenseError('AB12-'), isNotNull);
    expect(licenseError('AB--12'), isNotNull);
    expect(
      licenseError('AB 12'),
      contains('lettres, des chiffres et des tirets'),
    );
  });
}
