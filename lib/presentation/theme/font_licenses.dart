import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

void registerFontLicenses() => LicenseRegistry.addLicense(_appFontLicenses);

void registerWebFontLicenses() =>
    LicenseRegistry.addLicense(_webFallbackFontLicenses);

Stream<LicenseEntry> _appFontLicenses() async* {
  yield await _license('Barlow Condensed', 'assets/fonts/OFL.txt');
}

Stream<LicenseEntry> _webFallbackFontLicenses() async* {
  yield await _license('Roboto', 'assets/fonts/Roboto-OFL.txt');
  yield await _license(
    'Noto Sans Symbols',
    'assets/fonts/NotoSansSymbols-OFL.txt',
  );
  yield await _license(
    'Noto Color Emoji',
    'assets/fonts/NotoColorEmoji-OFL.txt',
  );
}

Future<LicenseEntry> _license(String font, String asset) async =>
    LicenseEntryWithLineBreaks([font], await rootBundle.loadString(asset));
