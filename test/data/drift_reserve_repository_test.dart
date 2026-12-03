import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:offmoney/application/change_log_entry.dart';
import 'package:offmoney/domain/money.dart';

import '../support/builders.dart';
import '../support/memory_repository.dart';

void main() {
  late MemoryRepository memory;

  setUp(() async => memory = await MemoryRepository.open());
  tearDown(() => memory.close());

  test('a new database starts with an empty Reserva', () async {
    expect(await memory.reserveNow(), Money.zero);
  });

  test('a change reaches the watchers', () async {
    final values = memory.reserve.watchReserve();
    final shown = expectLater(
      values,
      emitsInOrder([Money.zero, brl('4.250,00')]),
    );

    await memory.reserve.setReserve(brl('4.250,00'));

    await shown;
  });

  test('every change is logged with the value before and after', () async {
    await memory.reserve.setReserve(brl('4.250,00'));
    memory.clock.advance();

    await memory.reserve.setReserve(brl('300,00'));

    final log = (await memory.repository.snapshot()).changeLog;
    expect(
      [for (final entry in log) entry.action],
      [
        ChangeAction.reserveSet,
        ChangeAction.reserveSet,
      ],
    );
    final last = log.last;
    expect(last.occurredAt, DateTime.utc(2026, 11, 7, 12, 1));
    expect(last.monthId, isNull);
    expect(last.entityId, isNull);
    expect(jsonDecode(last.before!), {'reserveCents': 425000});
    expect(jsonDecode(last.after!), {'reserveCents': 30000});
  });

  test('a value the database refuses writes nothing', () async {
    await memory.reserve.setReserve(brl('80,00'));

    await expectLater(
      memory.reserve.setReserve(const Money(-1)),
      throwsA(anything),
    );

    expect(await memory.reserveNow(), brl('80,00'));
    expect((await memory.repository.snapshot()).changeLog, hasLength(1));
  });
}
