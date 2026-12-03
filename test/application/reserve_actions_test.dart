import 'package:flutter_test/flutter_test.dart';
import 'package:offmoney/application/rejections.dart';
import 'package:offmoney/application/reserve_actions.dart';
import 'package:offmoney/domain/money.dart';

import '../support/builders.dart';
import '../support/memory_repository.dart';

void main() {
  late MemoryRepository memory;
  late SetReserve setReserve;

  setUp(() async {
    memory = await MemoryRepository.open();
    setReserve = SetReserve(memory.reserve);
  });
  tearDown(() => memory.close());

  test('stores the typed value', () async {
    await setReserve(brl('4.250,00'));

    expect(await memory.reserveNow(), brl('4.250,00'));
  });

  test('accepts zero and the cap', () async {
    await setReserve(Money.max);
    expect(await memory.reserveNow(), Money.max);

    await setReserve(Money.zero);
    expect(await memory.reserveNow(), Money.zero);
  });

  for (final (label, value) in [
    ('a negative value', const Money(-1)),
    ('a value above the cap', Money.max + const Money(1)),
  ]) {
    test('rejects $label without writing', () async {
      await setReserve(brl('80,00'));

      await expectLater(
        setReserve(value),
        throwsA(
          isA<InvalidReserveException>().having(
            (rejection) => rejection.reserve,
            'reserve',
            value,
          ),
        ),
      );

      expect(await memory.reserveNow(), brl('80,00'));
    });
  }

  test('the rejection describes itself for diagnostics', () {
    expect(const InvalidReserveException(Money(-1)).toString(), contains('-1'));
  });
}
