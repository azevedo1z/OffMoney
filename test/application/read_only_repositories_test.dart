import 'package:flutter_test/flutter_test.dart';
import 'package:offmoney/application/month_actions.dart';
import 'package:offmoney/application/read_only_repositories.dart';
import 'package:offmoney/domain/card_color.dart';
import 'package:offmoney/domain/reference_month.dart';

import '../support/builders.dart';
import '../support/memory_repository.dart';
import '../support/snapshot_description.dart';

typedef Guarded = ({
  MemoryRepository memory,
  ReadOnlyMonthRepository months,
  ReadOnlyCardRepository cards,
});

Future<Guarded> guardedData() async {
  final memory = await MemoryRepository.open();
  addTearDown(memory.close);
  await memory.repository.setIncome(brl('1.000,00'));
  await memory.repository.addExpense(fixed('Condomínio', '750,00'));
  await memory.cards.addCard(name: 'Roxo', color: CardColor(0x8A05BE));
  return (
    memory: memory,
    months: ReadOnlyMonthRepository(memory.repository),
    cards: ReadOnlyCardRepository(memory.cards),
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
        planOf(PrepareClose(g.memory.clock.call)(await g.months.openMonth())),
      ),
      'new card': (g) =>
          g.cards.addCard(name: 'Verde', color: CardColor(0x00A000)),
      'card edit': (g) =>
          g.cards.updateCard(1, name: 'Verde', color: CardColor(0x00A000)),
      'card archive': (g) => g.cards.archiveCard(1),
    };
    for (final MapEntry(key: change, value: write) in writes.entries) {
      test(change, () async {
        final guarded = await guardedData();
        final before = await guarded.memory.repository.snapshot();

        await expectLater(write(guarded), throwsA(isA<ReadOnlyException>()));

        final after = await guarded.memory.repository.snapshot();
        expect(describeMonths(after), describeMonths(before));
        expect(after.cards, before.cards);
        expect(
          describeChanges(after.changeLog),
          describeChanges(before.changeLog),
        );
      });
    }
  });

  test('reading shows the stored data', () async {
    final guarded = await guardedData();

    final month = await guarded.months.openMonth();
    final cards = await guarded.cards.cards();

    expect(month.income, brl('1.000,00'));
    expect(month.entries.single.expense.name, 'Condomínio');
    expect(cards.single.name, 'Roxo');
  });

  test('importing a backup replaces the data', () async {
    final guarded = await guardedData();
    final backup = await guarded.memory.repository.snapshot();
    await guarded.memory.repository.addExpense(fixed('Luz', '90,00'));

    await guarded.months.replaceAll(backup);

    final month = await guarded.months.openMonth();
    expect(month.entries.map((entry) => entry.expense.name), ['Condomínio']);
  });
}
