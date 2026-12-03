import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offmoney/domain/money.dart';
import 'package:offmoney/presentation/providers.dart';
import 'package:offmoney/presentation/reserve/reserve_screen.dart';

import '../support/app_finders.dart';
import '../support/app_harness.dart';
import '../support/app_menu.dart';
import '../support/app_seeds.dart';
import '../support/builders.dart';

const explanation =
    'No fechamento, o saldo final do mês é somado à Reserva; um saldo '
    'negativo é descontado. Se for maior que a Reserva, o mês não fecha.';

final List<Override> readOnly = [readOnlyProvider.overrideWithValue(true)];

final Finder editValue = find.text('Editar valor');
final Finder saveButton = button('Salvar');

final Finder dialogTitle = find.descendant(
  of: find.byType(AlertDialog),
  matching: find.text('Reserva'),
);

Future<void> openReserve(AppHarness app) => choose(app, 'Reserva');

String dialogText(AppHarness app) =>
    app.tester.widget<TextField>(dialogField).controller?.text ?? '';

void main() {
  testApp('the menu has Reserva right after Gerenciar cartões', (app) async {
    await app.tap(find.byIcon(Icons.more_horiz_rounded));

    final labels = [
      for (final item in app.tester.widgetList<PopupMenuItem<Object?>>(
        find.byWidgetPredicate((widget) => widget is PopupMenuItem),
      ))
        (item.child! as Text).data,
    ];
    expect(labels.indexOf('Reserva'), labels.indexOf('Gerenciar cartões') + 1);
  });

  testApp('a new install shows an empty Reserva with its explanation', (
    app,
  ) async {
    await openReserve(app);

    expect(find.byType(ReserveScreen), findsOneWidget);
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Reserva')),
      findsOneWidget,
    );
    expect(find.byType(BackButton), findsOneWidget);
    expect(find.text('Valor guardado'), findsOneWidget);
    expect(find.text(r'R$ 0,00'), findsOneWidget);
    expect(editValue, findsOneWidget);
    expect(find.text(explanation), findsOneWidget);
  });

  testApp(
    'the value is shown in the large display style',
    (app) async {
      await openReserve(app);

      final value = app.tester.widget<Text>(find.text(r'R$ 4.250,00'));
      final theme = Theme.of(app.tester.element(find.byType(ReserveScreen)));
      expect(value.style, theme.textTheme.headlineLarge);
    },
    seed: seedReserve(brl('4.250,00')),
  );

  testApp(
    'Editar valor opens the dialog filled with the current value',
    (
      app,
    ) async {
      await openReserve(app);

      await app.tap(editValue);

      expect(dialogTitle, findsOneWidget);
      expect(dialogText(app), r'R$ 4.250,00');
      expect(textButton('Cancelar'), findsOneWidget);
      expect(saveButton, findsOneWidget);
    },
    seed: seedReserve(brl('4.250,00')),
  );

  testApp(
    'saving replaces the value and the screen shows it',
    (app) async {
      await openReserve(app);
      await app.tap(editValue);

      await app.enter(dialogField, '677000');
      await app.tap(saveButton);

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text(r'R$ 6.770,00'), findsOneWidget);
      expect(await app.wait(app.memory.reserveNow()), brl('6.770,00'));
    },
    seed: seedReserve(brl('4.250,00')),
  );

  testApp('Cancelar keeps the value', (app) async {
    await openReserve(app);
    await app.tap(editValue);
    await app.enter(dialogField, '677000');

    await app.tap(textButton('Cancelar'));

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text(r'R$ 4.250,00'), findsOneWidget);
    expect(await app.wait(app.memory.reserveNow()), brl('4.250,00'));
  }, seed: seedReserve(brl('4.250,00')));

  testApp('typing 0 saves an empty Reserva', (app) async {
    await openReserve(app);
    await app.tap(editValue);

    await app.enter(dialogField, '');
    await app.enter(dialogField, '0');
    expect(dialogText(app), r'R$ 0,00');
    await app.tap(saveButton);

    expect(find.text(r'R$ 0,00'), findsOneWidget);
    expect(await app.wait(app.memory.reserveNow()), Money.zero);
  }, seed: seedReserve(brl('80,00')));

  testApp(
    'an empty field asks for the value and saves nothing',
    (app) async {
      await openReserve(app);
      await app.tap(editValue);

      await app.enter(dialogField, '');
      await app.tap(saveButton);

      expect(find.text('Informe o valor da Reserva'), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(await app.wait(app.memory.reserveNow()), brl('80,00'));
    },
    seed: seedReserve(brl('80,00')),
  );

  testApp('a failed save says so and allows another try', (app) async {
    await openReserve(app);
    await app.tap(editValue);
    await app.wait(
      app.memory.database.customStatement(
        'CREATE TRIGGER fail_reserve BEFORE UPDATE ON reserves '
        "BEGIN SELECT RAISE(ABORT, 'forced'); END",
      ),
    );
    await app.enter(dialogField, '677000');

    await app.tap(saveButton);

    expect(app.tester.takeException(), isA<Exception>());
    expect(find.text('Erro. Nada foi alterado.'), findsOneWidget);
    expect(isEnabled(app.tester, saveButton), isTrue);
  });

  testApp(
    'read-only keeps the menu item and shows the value without Editar valor',
    (app) async {
      await openReserve(app);

      expect(find.text(r'R$ 4.250,00'), findsOneWidget);
      expect(find.text(explanation), findsOneWidget);
      expect(editValue, findsNothing);
    },
    seed: seedReserve(brl('4.250,00')),
    overrides: readOnly,
  );

  testApp('the month screen has no Reserva row', (app) async {
    expect(find.text('Reserva'), findsNothing);
    expect(find.text(r'R$ 4.250,00'), findsNothing);
  }, seed: seedReserve(brl('4.250,00')));
}
