import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offmoney/application/read_only_repositories.dart';
import 'package:offmoney/presentation/providers.dart';
import 'package:offmoney/presentation/startup.dart';
import 'package:sqlite3/sqlite3.dart';

import '../support/app_harness.dart';
import '../support/app_seeds.dart';
import '../support/fake_theme_mode_store.dart';
import '../support/memory_repository.dart';

const startupFailed = 'Não foi possível abrir os dados. Feche e abra o app.';

Future<FakeThemeModeStore> openThemeModeStore() async =>
    FakeThemeModeStore(ThemeMode.system);

Future<MemoryRepository> openMemory(WidgetTester tester, {Seed? seed}) async {
  final memory = (await tester.runAsync(MemoryRepository.open))!;
  addTearDown(() => tester.runAsync(memory.close));
  if (seed != null) await tester.runAsync(() => seed(memory));
  return memory;
}

Future<Widget> start(
  WidgetTester tester,
  MemoryRepository memory, {
  bool readOnly = false,
}) async => (await tester.runAsync(
  () => startApp(
    openRepositories: () => (
      months: memory.repository,
      cards: memory.cards,
      reserve: memory.reserve,
    ),
    openThemeModeStore: openThemeModeStore,
    clock: memory.clock.call,
    readOnly: readOnly,
  ),
))!;

Future<void> show(WidgetTester tester, Widget app) async {
  await tester.pumpWidget(app);
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pump();
}

Future<void> dispose(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 1));
}

Future<void> withoutMonths(MemoryRepository memory) =>
    memory.database.delete(memory.database.months).go();

void main() {
  testWidgets('opens the app on the open month', (tester) async {
    final memory = await openMemory(tester);

    await show(tester, await start(tester, memory));

    expect(find.text('nov/2026'), findsOneWidget);
    await dispose(tester);
  });

  testWidgets('shows an error screen when the database cannot open', (
    tester,
  ) async {
    final app = await startApp(
      openRepositories: () => throw const FileSystemException('locked'),
      openThemeModeStore: openThemeModeStore,
      clock: TestClock().call,
      readOnly: false,
    );
    expect(tester.takeException(), isA<FileSystemException>());

    await tester.pumpWidget(app);

    expect(find.text(startupFailed), findsOneWidget);
  });

  testWidgets('shows an error screen when the month cannot start', (
    tester,
  ) async {
    final memory = await openMemory(
      tester,
      seed: failingOn('months', withoutMonths),
    );

    final app = await start(tester, memory);
    expect(tester.takeException(), isA<SqliteException>());
    await tester.pumpWidget(app);

    expect(find.text(startupFailed), findsOneWidget);
  });

  testWidgets(
    'a read-only start creates the first month and wraps the repositories',
    (tester) async {
      final memory = await openMemory(tester, seed: withoutMonths);

      await show(tester, await start(tester, memory, readOnly: true));

      final container = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      );
      expect(find.text('nov/2026'), findsOneWidget);
      expect(find.text('Fechar mês'), findsNothing);
      expect(
        container.read(monthRepositoryProvider),
        isA<ReadOnlyMonthRepository>(),
      );
      expect(
        container.read(cardRepositoryProvider),
        isA<ReadOnlyCardRepository>(),
      );
      expect(
        container.read(reserveRepositoryProvider),
        isA<ReadOnlyReserveRepository>(),
      );
      await dispose(tester);
    },
  );
}
