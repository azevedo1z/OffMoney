import 'package:flutter_test/flutter_test.dart';
import 'package:offmoney/application/card_repository.dart';
import 'package:offmoney/application/month_actions.dart';
import 'package:offmoney/application/month_repository.dart';
import 'package:offmoney/application/read_only_repositories.dart';
import 'package:offmoney/application/reserve_repository.dart';
import 'package:offmoney/domain/card_color.dart';
import 'package:offmoney/domain/expense.dart';
import 'package:offmoney/domain/reference_month.dart';

import '../support/app_harness.dart';
import '../support/app_seeds.dart';
import '../support/builders.dart';
import '../support/memory_repository.dart';
import '../support/snapshot_description.dart';

typedef Guarded = ({
  MemoryRepository memory,
  ReadOnlyMonthRepository months,
  ReadOnlyCardRepository cards,
  ReadOnlyReserveRepository reserve,
});

typedef Read =
    Future<Object?> Function(
      MonthRepository months,
      CardRepository cards,
      ReserveRepository reserve,
    );

Future<Guarded> guardedData(List<Seed> seeds) async {
  final memory = await MemoryRepository.open();
  addTearDown(memory.close);
  for (final seed in seeds) {
    await seed(memory);
  }
  return (
    memory: memory,
    months: ReadOnlyMonthRepository(memory.repository),
    cards: ReadOnlyCardRepository(memory.cards),
    reserve: ReadOnlyReserveRepository(memory.reserve),
  );
}

void main() {
  group('every change is refused and leaves the data as it was', () {
    final writes = <String, Future<void> Function(Guarded guarded)>{
      'income': (g) => g.months.setIncome(brl('2.000,00')),
      'reference': (g) => g.months.setOpenReference(ReferenceMonth(2026, 12)),
      'new expense': (g) => g.months.addExpense(fixed('Luz', '90,00')),
      'expense edit': (g) => g.months.updateExpense(1, fixed('Luz', '90,00')),
      'expense removal': (g) => g.months.deleteExpense(1),
      'month close': (g) async => g.months.applyClose(
        planOf(
          PrepareClose(g.memory.clock.call)(
            await g.months.openMonth(),
            reserve: await g.memory.reserveNow(),
          ),
        ),
      ),
      'new card': (g) =>
          g.cards.addCard(name: 'Verde', color: CardColor(0x00A000)),
      'card edit': (g) =>
          g.cards.updateCard(1, name: 'Verde', color: CardColor(0x00A000)),
      'card archive': (g) => g.cards.archiveCard(1),
      'Reserva': (g) => g.reserve.setReserve(brl('2.000,00')),
    };
    for (final MapEntry(key: change, value: write) in writes.entries) {
      test(change, () async {
        final guarded = await guardedData([
          seedRent,
          seedCards,
          seedReserve(brl('300,00')),
        ]);
        final before = await guarded.memory.repository.snapshot();
        final reserveBefore = await guarded.memory.reserveNow();

        await expectLater(write(guarded), throwsA(isA<ReadOnlyException>()));

        final after = await guarded.memory.repository.snapshot();
        expect(describeMonths(after), describeMonths(before));
        expect(after.cards, before.cards);
        expect(
          describeChanges(after.changeLog),
          describeChanges(before.changeLog),
        );
        expect(await guarded.memory.reserveNow(), reserveBefore);
      });
    }
  });

  group('every read shows what is stored', () {
    final reads = <String, Read>{
      'open month': (months, _, _) async =>
          (await months.openMonth()).reference,
      'open month stream': (months, _, _) async =>
          (await months.watchOpenMonth().first).reference,
      'month by id': (months, _, _) async =>
          (await months.watchMonth(1).first).reference,
      'closed months': (months, _, _) async => [
        for (final month in await months.watchClosedMonths().first)
          month.reference,
      ],
      'latest closed reference': (months, _, _) =>
          months.latestClosedReference(),
      'used names': (months, _, _) => months.usedNames(ExpenseCategory.fixed),
      'backup snapshot': (months, _, _) async =>
          describeMonths(await months.snapshot()),
      'cards': (_, cards, _) async => [
        for (final card in await cards.cards()) card.name,
      ],
      'cards stream': (_, cards, _) async => [
        for (final card in await cards.watchCards().first) card.name,
      ],
      'Reserva': (_, _, reserve) => reserve.watchReserve().first,
    };
    for (final MapEntry(key: read, value: readOf) in reads.entries) {
      test(read, () async {
        final guarded = await guardedData([
          seedRent,
          seedCards,
          seedReserve(brl('300,00')),
          closeNovember,
        ]);

        final shown = await readOf(
          guarded.months,
          guarded.cards,
          guarded.reserve,
        );

        expect(
          shown,
          await readOf(
            guarded.memory.repository,
            guarded.memory.cards,
            guarded.memory.reserve,
          ),
        );
      });
    }
  });

  test('importing a backup replaces the data', () async {
    final guarded = await guardedData([seedRent]);
    final backup = await guarded.memory.repository.snapshot();
    await guarded.memory.repository.addExpense(fixed('Luz', '90,00'));

    await guarded.months.replaceAll(backup);

    final month = await guarded.months.openMonth();
    expect(month.entries.map((entry) => entry.expense.name), ['Condomínio']);
  });

  test('the first empty month can still be created', () async {
    final guarded = await guardedData([]);
    await guarded.memory.database.delete(guarded.memory.database.months).go();

    await guarded.months.ensureOpenMonth(ReferenceMonth(2026, 11));

    expect(
      (await guarded.months.openMonth()).reference,
      ReferenceMonth(2026, 11),
    );
  });
}
