import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offmoney/application/month_repository.dart';
import 'package:offmoney/domain/money.dart';
import 'package:offmoney/presentation/close_month/close_month_screen.dart';
import 'package:offmoney/presentation/l10n/generated/app_localizations.dart';
import 'package:offmoney/presentation/providers.dart';
import 'package:offmoney/presentation/shared/grouped_section.dart';
import 'package:sqlite3/sqlite3.dart';

import '../support/app_finders.dart';
import '../support/app_harness.dart';
import '../support/app_seeds.dart';
import '../support/builders.dart';
import '../support/memory_repository.dart';

final Finder newIncome = field('Entrada');
final Finder closeButton = button('Fechar mês');
final Finder editReserveButton = find.text('Editar Reserva');
final Finder saveButton = button('Salvar');
final Finder reserveRow = find.widgetWithText(ListTile, 'Reserva');

Finder reserveBefore(String amount) => find.text('$amount\u00A0→');

Seed monthWith({
  required String income,
  required String spent,
  required Money reserve,
}) => (memory) async {
  await memory.repository.setIncome(brl(income));
  await memory.repository.addExpense(fixed('Aluguel', spent));
  await memory.reserve.setReserve(reserve);
};

Future<void> openClose(AppHarness app) => app.tap(find.text('Fechar mês'));

Finder sectionOf(Finder child) =>
    find.ancestor(of: child, matching: find.byType(GroupedSection));

void main() {
  testApp(
    'a digit typed and then erased keeps the previous income',
    (app) async {
      await app.tap(find.text('Fechar mês'));
      await app.enter(newIncome, '5');
      expect(find.text(r'R$ 0,05 (informada)'), findsOneWidget);

      await app.backspace(newIncome);
      expect(find.text(r'R$ 4.800,00 (mantida)'), findsOneWidget);
      await app.tap(closeButton);

      expect(find.text('dez/2026'), findsOneWidget);
      expect(
        textOf(app.tester, const Key('auditLine')),
        startsWith('4.800,00 - ('),
      );
    },
    seed: seedSampleMonth,
  );

  testApp('closes with the income typed for the new month', (app) async {
    await app.tap(find.text('Fechar mês'));
    await app.enter(newIncome, '600000');
    expect(find.text(r'R$ 6.000,00 (informada)'), findsOneWidget);

    await app.tap(closeButton);

    expect(find.text('dez/2026'), findsOneWidget);
    expect(
      textOf(app.tester, const Key('auditLine')),
      startsWith('6.000,00 - ('),
    );
  }, seed: seedSampleMonth);

  testApp(
    'a failed close says so and keeps the month open',
    (app) async {
      await app.tap(find.text('Fechar mês'));
      await app.tap(closeButton);

      expect(app.tester.takeException(), isA<SqliteException>());
      expect(
        find.text('Erro. Nada foi alterado.'),
        findsOneWidget,
      );
      expect(isEnabled(app.tester, closeButton), isTrue);
      await app.tap(find.byType(BackButton));
      expect(find.text('nov/2026'), findsOneWidget);
    },
    seed: failingOn('months', seedSampleMonth),
  );

  testApp('back is ignored while the close is in progress', (app) async {
    await app.tap(find.text('Fechar mês'));
    app.repository.holdWrites();
    await app.tap(closeButton);

    await app.pressBack();
    expect(find.text('Fechar nov/2026'), findsOneWidget);

    app.repository.releaseWrites();
    await app.settle();
    expect(find.text('dez/2026'), findsOneWidget);
  }, seed: seedSampleMonth);

  group('the Reserva in the preview', () {
    testApp(
      'shows the Reserva before and after right under the Saldo final',
      (app) async {
        await openClose(app);

        expect(row('Saldo final', r'R$ 2.520,00'), findsOneWidget);
        expect(reserveBefore(r'R$ 4.250,00'), findsOneWidget);
        expect(row('Reserva', r'R$ 6.770,00'), findsOneWidget);
        expect(
          sectionOf(find.text('Reserva')).evaluate().single,
          sectionOf(find.text('Saldo final')).evaluate().single,
        );
        expect(
          app.tester.getTopLeft(find.text('Reserva')).dy,
          greaterThan(app.tester.getTopLeft(find.text('Saldo final')).dy),
        );
      },
      seed: monthWith(
        income: '5.000,00',
        spent: '2.480,00',
        reserve: brl('4.250,00'),
      ),
    );

    testApp(
      'shows both sides equal when the balance is zero',
      (app) async {
        await openClose(app);

        expect(reserveBefore(r'R$ 80,00'), findsOneWidget);
        expect(row('Reserva', r'R$ 80,00'), findsOneWidget);
      },
      seed: monthWith(income: '750,00', spent: '750,00', reserve: brl('80,00')),
    );

    testApp(
      'keeps small values on one line',
      (app) async {
        await openClose(app);

        expect(
          app.tester.getTopLeft(reserveBefore(r'R$ 4.250,00')).dy,
          app.tester.getTopLeft(find.text(r'R$ 6.770,00')).dy,
        );
      },
      seed: monthWith(
        income: '5.000,00',
        spent: '2.480,00',
        reserve: brl('4.250,00'),
      ),
    );

    const largest = r'R$ 999.999.999,99';

    testApp(
      'breaks after the arrow with the largest values on a phone',
      (app) async {
        await app.usePhoneScreen();
        await openClose(app);

        final before = reserveBefore(largest);
        final after = find.descendant(
          of: reserveRow,
          matching: find.text(largest),
        );
        expect(app.tester.takeException(), isNull);
        expect(
          app.tester.getTopLeft(after).dy,
          greaterThan(app.tester.getTopLeft(before).dy),
        );
        expect(
          app.tester.getTopRight(after).dx,
          app.tester.getTopRight(before).dx,
        );
      },
      seed: monthWith(income: '750,00', spent: '750,00', reserve: Money.max),
    );

    testApp(
      'the Reserva row stays whole with a large font on a phone',
      (app) async {
        await app.usePhoneScreen();
        app.tester.view.physicalSize = const Size(1080, 7200);
        await openClose(app);
        final errors = <FlutterErrorDetails>[];
        final reportError = FlutterError.onError;
        FlutterError.onError = errors.add;

        app.tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(
          app.tester.platformDispatcher.clearTextScaleFactorTestValue,
        );
        await app.settle();
        FlutterError.onError = reportError;

        expect(
          [
            for (final error in errors)
              if ('${error.exception}'.contains('overflowed')) error.exception,
          ],
          isEmpty,
        );
        final tile = app.tester.getRect(reserveRow);
        for (final text in [
          find.descendant(of: reserveRow, matching: find.text('Reserva')),
          reserveBefore(largest),
          find.descendant(of: reserveRow, matching: find.text(largest)),
        ]) {
          final rect = app.tester.getRect(text);
          expect(rect.left, greaterThanOrEqualTo(tile.left));
          expect(rect.right, lessThanOrEqualTo(tile.right));
        }
      },
      seed: monthWith(income: '750,00', spent: '750,00', reserve: Money.max),
    );

    testApp(
      'every preview row stays whole with a large font on a phone',
      (app) async {
        await openClose(app);
        final errors = <FlutterErrorDetails>[];
        final reportError = FlutterError.onError;
        FlutterError.onError = errors.add;

        await app.usePhoneScreen();
        app.tester.view.physicalSize = const Size(1080, 7200);
        app.tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(
          app.tester.platformDispatcher.clearTextScaleFactorTestValue,
        );
        await app.settle();
        FlutterError.onError = reportError;

        expect([for (final error in errors) error.exception], isEmpty);
        expect(find.text('Geladeira duas portas'), findsOneWidget);
        for (final tile in find.byType(ListTile).evaluate()) {
          final bounds = app.tester.getRect(find.byWidget(tile.widget));
          for (final text
              in find
                  .descendant(
                    of: find.byWidget(tile.widget),
                    matching: find.byType(Text),
                  )
                  .evaluate()) {
            final rect = app.tester.getRect(find.byWidget(text.widget));
            expect(rect.left, greaterThanOrEqualTo(bounds.left));
            expect(rect.right, lessThanOrEqualTo(bounds.right));
          }
        }
      },
      seed: (memory) async {
        await seedSampleMonth(memory);
        await memory.repository.addExpense(
          installment('Geladeira duas portas', '12.345,67', 9, 10),
        );
        await memory.reserve.setReserve(brl('100.000,00'));
      },
    );

    testApp(
      'confirming moves the balance into the Reserva',
      (app) async {
        await openClose(app);

        await app.tap(closeButton);

        expect(find.text('dez/2026'), findsOneWidget);
        expect(await app.wait(app.memory.reserveNow()), brl('6.770,00'));
      },
      seed: monthWith(
        income: '5.000,00',
        spent: '2.480,00',
        reserve: brl('4.250,00'),
      ),
    );

    testApp(
      'a Reserva changed during the close writes nothing and refreshes',
      (app) async {
        await openClose(app);
        app.repository.holdWrites();
        await app.tap(closeButton);

        await app.wait(app.memory.reserve.setReserve(brl('2.000,00')));
        await app.settle();
        expect(reserveBefore(r'R$ 1.000,00'), findsOneWidget);

        app.repository.releaseWrites();
        await app.settle();

        expect(app.tester.takeException(), isA<ReserveConflictException>());
        expect(find.text('Erro. Nada foi alterado.'), findsOneWidget);
        expect(find.text('Fechar nov/2026'), findsOneWidget);
        expect(reserveBefore(r'R$ 2.000,00'), findsOneWidget);
        expect(row('Reserva', r'R$ 4.520,00'), findsOneWidget);
        expect(isEnabled(app.tester, closeButton), isTrue);
      },
      seed: monthWith(
        income: '5.000,00',
        spent: '2.480,00',
        reserve: brl('1.000,00'),
      ),
    );
  });

  group('a deficit the Reserva cannot cover', () {
    const insufficient = 'Saldo negativo maior que a Reserva';

    testApp(
      'blocks the close with the balance and the Reserva',
      (app) async {
        await openClose(app);

        expect(find.text(insufficient), findsOneWidget);
        expect(
          find.text(
            r'Saldo final -R$ 300,00, Reserva R$ 100,00. Aumente a Reserva '
            'ou a Entrada, ou reduza os gastos.',
          ),
          findsOneWidget,
        );
        expect(editReserveButton, findsOneWidget);
        expect(closeButton, findsNothing);
      },
      seed: monthWith(
        income: '100,00',
        spent: '400,00',
        reserve: brl('100,00'),
      ),
    );

    testApp(
      'shows the Reserva together with the invalid items',
      (app) async {
        await openClose(app);

        expect(find.text(insufficient), findsOneWidget);
        expect(find.text('Pão'), findsOneWidget);
      },
      seed: (memory) async {
        await monthWith(
          income: '100,00',
          spent: '400,00',
          reserve: Money.zero,
        )(memory);
        await memory.repository.addExpense(variable('Pão', '7,00'));
      },
    );

    testApp(
      'Editar Reserva with enough brings the close form back',
      (app) async {
        await openClose(app);
        await app.tap(editReserveButton);

        await app.enter(dialogField, '50000');
        await app.tap(saveButton);

        expect(find.text(insufficient), findsNothing);
        expect(closeButton, findsOneWidget);
        expect(reserveBefore(r'R$ 500,00'), findsOneWidget);
        expect(row('Reserva', r'R$ 200,00'), findsOneWidget);
      },
      seed: monthWith(
        income: '100,00',
        spent: '400,00',
        reserve: brl('100,00'),
      ),
    );

    testApp(
      'Editar Reserva with too little keeps the close blocked',
      (app) async {
        await openClose(app);
        await app.tap(editReserveButton);

        await app.enter(dialogField, '29999');
        await app.tap(saveButton);

        expect(find.text(insufficient), findsOneWidget);
        expect(
          find.textContaining(r'Reserva R$ 299,99.'),
          findsOneWidget,
        );
        expect(closeButton, findsNothing);
      },
      seed: monthWith(
        income: '100,00',
        spent: '400,00',
        reserve: brl('100,00'),
      ),
    );
  });

  testApp(
    'a Reserva that would pass the cap blocks the close',
    (app) async {
      await openClose(app);

      expect(find.text('A Reserva passaria do limite'), findsOneWidget);
      expect(
        find.text(
          r'Reserva R$ 999.999.999,99 mais o saldo final R$ 1,00 passa de '
          r'R$ 999.999.999,99.',
        ),
        findsOneWidget,
      );
      expect(editReserveButton, findsOneWidget);
      expect(closeButton, findsNothing);
    },
    seed: monthWith(income: '2,00', spent: '1,00', reserve: Money.max),
  );

  testWidgets('a failed load of the Reserva is not a crash', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          openMonthProvider.overrideWith(
            (ref) => Stream.value(openMonth(income: brl('1.000,00'))),
          ),
          reserveProvider.overrideWith(
            (ref) => Stream.error(Exception('load')),
          ),
          clockProvider.overrideWithValue(TestClock().call),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: CloseMonthScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(closeButton, findsNothing);
  });

  testWidgets('a failed load of the open month is not a crash', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          openMonthProvider.overrideWith(
            (ref) => Stream.error(Exception('load')),
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: CloseMonthScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Fechar mês'), findsOneWidget);
  });
}
