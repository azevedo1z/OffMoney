import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const sqlite3WasmVersion = '3.5.2';

String lockedVersion(String package) {
  final lock = File('pubspec.lock').readAsStringSync();
  final entry = RegExp(
    '^  $package:\r?\n(?:    .*\r?\n)*?    version: "([^"]+)"',
    multiLine: true,
  ).firstMatch(lock);
  if (entry == null) fail('$package is not in pubspec.lock');
  return entry.group(1)!;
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
          'update sqlite3WasmVersion.',
    );
  });

  test('the browser files the database needs are in web/', () {
    for (final file in ['sqlite3.wasm', 'drift_worker.js']) {
      expect(File('web/$file').existsSync(), isTrue, reason: file);
    }
  });
}
