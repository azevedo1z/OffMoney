import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:offmoney/domain/money.dart';
import 'package:sqlite3/sqlite3.dart';

import '../support/memory_repository.dart';

const _entities =
    'SELECT name, sql FROM sqlite_master '
    "WHERE name NOT LIKE 'sqlite_%' ORDER BY name";

List<String> _entitiesOf(Iterable<Map<String, Object?>> rows) => [
  for (final row in rows) '${row['name']}: ${row['sql']}',
];

void main() {
  test('the tables match the schema saved for the current version', () async {
    final memory = await MemoryRepository.open();
    addTearDown(memory.close);
    final version = memory.database.schemaVersion;
    final saved =
        jsonDecode(
              File(
                'drift_schemas/offmoney/drift_schema_v$version.json',
              ).readAsStringSync(),
            )
            as Map<String, Object?>;
    final expected = sqlite3.openInMemory();
    addTearDown(expected.close);
    for (final entity in saved['fixed_sql']! as List<Object?>) {
      final statements = (entity! as Map<String, Object?>)['sql']!;
      for (final statement in statements as List<Object?>) {
        expected.execute(
          (statement! as Map<String, Object?>)['sql']! as String,
        );
      }
    }

    final live = await memory.database.customSelect(_entities).get();

    expect(
      _entitiesOf([for (final row in live) row.data]),
      _entitiesOf(expected.select(_entities)),
    );
  });

  group('the Reserva table', () {
    late MemoryRepository memory;

    setUp(() async => memory = await MemoryRepository.open());
    tearDown(() => memory.close());

    test('a new database holds the single row with an empty Reserva', () async {
      final rows = await memory.database.select(memory.database.reserves).get();

      expect([for (final row in rows) (row.id, row.amountCents)], [(1, 0)]);
    });

    final aboveCap = Money.max.cents + 1;
    final invalidStatements = {
      'a second row': 'INSERT INTO reserves (id, amount_cents) VALUES (2, 0)',
      'a negative Reserva': 'UPDATE reserves SET amount_cents = -1',
      'a Reserva above the cap': 'UPDATE reserves SET amount_cents = $aboveCap',
    };
    for (final MapEntry(key: description, value: statement)
        in invalidStatements.entries) {
      test('rejects $description', () async {
        await expectLater(
          memory.database.customStatement(statement),
          throwsA(isA<SqliteException>()),
        );
      });
    }

    test('accepts a Reserva exactly at the cap', () async {
      await memory.database.customStatement(
        'UPDATE reserves SET amount_cents = ${Money.max.cents}',
      );

      expect(await memory.reserveNow(), Money.max);
    });
  });
}
