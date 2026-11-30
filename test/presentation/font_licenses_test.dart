import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offmoney/presentation/theme/font_licenses.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (font, copyright) in [
    ('Barlow Condensed', 'The Barlow Project Authors'),
    ('Roboto', 'The Roboto Project Authors'),
  ]) {
    test('lists $font under its SIL Open Font License', () async {
      addTearDown(LicenseRegistry.reset);

      registerFontLicenses();
      final entries = await LicenseRegistry.licenses.toList();

      final license = entries
          .singleWhere((entry) => entry.packages.contains(font))
          .paragraphs
          .map((paragraph) => paragraph.text)
          .join('\n');
      expect(license, contains('SIL Open Font License'));
      expect(license, contains(copyright));
    });
  }
}
