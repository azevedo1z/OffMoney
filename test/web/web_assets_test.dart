import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/serve_web.dart';

const sqlite3WasmVersion = '3.5.2';

const pinnedSha256 = {
  'web/sqlite3.wasm':
      '13d3f11d05b39ba0618a7115fb41640a5d48b6300f5d3f325f554b42bd6688a4',
  'web/fallback-fonts/roboto/v32/KFOmCnqEu92Fr1Me4GZLCzYlKw.woff2':
      '35b02ca266b79eb4996590f15817425a1ce9ebf48f84471843233ff614656bf2',
  'web/fallback-fonts/notosanssymbols/v43/rP2up3q65FkAtHfwd-eIS2brbDN6gxP34F9jRRCe4W3gfQ8gb_VFRkzrbQ.woff2':
      '08202e258ea583254c036cff46a7077bb5af4f82c41a6c0a6775f6e44d99f1aa',
  'web/fallback-fonts/notocoloremoji/v32/Yq6P-KqIXTD0t4D9z1ESnKM3-HpFabsE4tq3luCC7p-aXxcn.0.woff2':
      '928e12b560823ba9fe0de01abbdbf35c40fb4c4f27700d4b27b884240df84e1a',
  'web/fallback-fonts/notocoloremoji/v32/Yq6P-KqIXTD0t4D9z1ESnKM3-HpFabsE4tq3luCC7p-aXxcn.1.woff2':
      '3d6dc79812ee744ecdd79edfec5615e453e6fee42a235cc1694ff029f9fbe2f3',
  'web/fallback-fonts/notocoloremoji/v32/Yq6P-KqIXTD0t4D9z1ESnKM3-HpFabsE4tq3luCC7p-aXxcn.2.woff2':
      'c62ab44e5774c86279e001e15df0d4c67cdd518bdc7366dc47f1b59c0f5cf041',
  'web/fallback-fonts/notocoloremoji/v32/Yq6P-KqIXTD0t4D9z1ESnKM3-HpFabsE4tq3luCC7p-aXxcn.3.woff2':
      '51f31d10bc2be987f091db1d4fd355403b94bd082a0bde87eb7cffcdffdd0865',
  'web/fallback-fonts/notocoloremoji/v32/Yq6P-KqIXTD0t4D9z1ESnKM3-HpFabsE4tq3luCC7p-aXxcn.4.woff2':
      '23e92d2e456d91ea146de276706d651f2172488df30abe65e5e5cc451023c787',
  'web/fallback-fonts/notocoloremoji/v32/Yq6P-KqIXTD0t4D9z1ESnKM3-HpFabsE4tq3luCC7p-aXxcn.5.woff2':
      '54c838d33459c44173e7301f6ee1ceb5c5246d059878c3e4d4e45bae09e36b30',
  'web/fallback-fonts/notocoloremoji/v32/Yq6P-KqIXTD0t4D9z1ESnKM3-HpFabsE4tq3luCC7p-aXxcn.6.woff2':
      '1880e91255718a7d7b4587a5525bc46b2e37b32d788850f09cc1bdf2ffd74851',
  'web/fallback-fonts/notocoloremoji/v32/Yq6P-KqIXTD0t4D9z1ESnKM3-HpFabsE4tq3luCC7p-aXxcn.7.woff2':
      'ff36706720fd0d853059b1025d7d0928fa71d9eba8fd2a4afe86191fc3657eef',
  'web/fallback-fonts/notocoloremoji/v32/Yq6P-KqIXTD0t4D9z1ESnKM3-HpFabsE4tq3luCC7p-aXxcn.8.woff2':
      'ee9007c489ff2b25249350c44325bfe91830870d4c89addd8ccf363321064242',
  'web/fallback-fonts/notocoloremoji/v32/Yq6P-KqIXTD0t4D9z1ESnKM3-HpFabsE4tq3luCC7p-aXxcn.9.woff2':
      '2c6df98bda8729b0df325c2218482d6d4772f44e78694663778e023d4d9acc7a',
  'web/fallback-fonts/notocoloremoji/v32/Yq6P-KqIXTD0t4D9z1ESnKM3-HpFabsE4tq3luCC7p-aXxcn.10.woff2':
      '203659edb0aed836ac36ce7659bc30cd706b4fbc2d73624ceb803bc218ccdd44',
  'web/fallback-fonts/notocoloremoji/v32/Yq6P-KqIXTD0t4D9z1ESnKM3-HpFabsE4tq3luCC7p-aXxcn.11.woff2':
      '385e562ebc59d03f50366b7ba80fe833bd22ca4e0fa3ccfd6c93f681e20d3477',
};

String lockedVersion(String package) {
  final lock = File('pubspec.lock').readAsStringSync();
  final entry = RegExp(
    '^  $package:\\r?\\n(?:    .*\\r?\\n)*?    version: "([^"]+)"',
    multiLine: true,
  ).firstMatch(lock);
  if (entry == null) fail('$package is not in pubspec.lock');
  return entry.group(1)!;
}

String webEngineSource(String path) {
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot == null) fail('FLUTTER_ROOT is not set');
  final file = File(
    '$flutterRoot/bin/cache/flutter_web_sdk/lib/_engine/engine/$path',
  );
  if (!file.existsSync()) fail('Run "flutter precache --web": $path missing');
  return file.readAsStringSync();
}

void main() {
  test('the browser SQLite module matches the locked sqlite3 package', () {
    expect(
      lockedVersion('sqlite3'),
      sqlite3WasmVersion,
      reason:
          'web/sqlite3.wasm comes from the sqlite3-$sqlite3WasmVersion '
          'release of sqlite3.dart. Download sqlite3.wasm from the release '
          'that matches the new version, recompile web/drift_worker.js and '
          'update sqlite3WasmVersion and its hash.',
    );
  });

  group('the committed browser binaries are the verified ones', () {
    pinnedSha256.forEach((path, sha256Hex) {
      test(path.split('/').last, () {
        final bytes = File(path).readAsBytesSync();

        expect(sha256.convert(bytes).toString(), sha256Hex);
      });
    });
  });

  test('every font the web engine downloads by default is served', () {
    final roboto = RegExp(
      r"fontFallbackBaseUrl\}(roboto/[^']+)",
    ).firstMatch(webEngineSource('canvaskit/fonts.dart'))!.group(1)!;
    final fallbackData = webEngineSource('font_fallback_data.dart');
    final noto = RegExp(
      "'((?:notocoloremoji|notosanssymbols)/[^']+)'",
    ).allMatches(fallbackData).map((match) => match.group(1)!);
    expect(noto, isNotEmpty);

    for (final path in [roboto, ...noto]) {
      expect(
        pinnedSha256.containsKey('web/fallback-fonts/$path'),
        isTrue,
        reason: 'The engine asks for $path; serve it from web/fallback-fonts',
      );
    }
  });

  test('the page declares the same policy the local server sends', () {
    final page = File('web/index.html').readAsStringSync();
    final declared = RegExp(
      'http-equiv="Content-Security-Policy" content="([^"]+)"',
    ).firstMatch(page)!.group(1);

    expect(
      declared,
      contentSecurityPolicy.replaceFirst("; frame-ancestors 'none'", ''),
    );
  });
}
