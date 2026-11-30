import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offmoney/presentation/theme/font_licenses.dart';

Future<String?> licenseOf(String font) async {
  final entries = await LicenseRegistry.licenses.toList();
  final matches = entries.where((entry) => entry.packages.contains(font));
  if (matches.isEmpty) return null;
  return matches.single.paragraphs.map((p) => p.text).join('\n');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => addTearDown(LicenseRegistry.reset));

  test('the app lists its bundled display font under the OFL', () async {
    registerFontLicenses();

    final license = await licenseOf('Barlow Condensed');

    expect(license, contains('SIL Open Font License'));
    expect(license, contains('The Barlow Project Authors'));
    expect(await licenseOf('Roboto'), isNull);
  });

  for (final (font, copyright) in [
    ('Roboto', 'The Roboto Project Authors'),
    ('Noto Sans Symbols', 'The Noto Project Authors'),
    ('Noto Color Emoji', 'Google Inc.'),
  ]) {
    test('the browser build lists $font under the OFL', () async {
      registerWebFontLicenses();

      final license = await licenseOf(font);

      expect(license, contains('SIL Open Font License'));
      expect(license, contains(copyright));
    });
  }
}
