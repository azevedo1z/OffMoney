import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

void registerFontLicenses() => LicenseRegistry.addLicense(_fontLicenses);

Stream<LicenseEntry> _fontLicenses() async* {
  yield await _license('Barlow Condensed', 'assets/fonts/OFL.txt');
  yield await _license('Roboto', 'assets/fonts/Roboto-OFL.txt');
}

Future<LicenseEntry> _license(String font, String asset) async =>
    LicenseEntryWithLineBreaks([font], await rootBundle.loadString(asset));
