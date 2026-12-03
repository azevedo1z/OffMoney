import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offmoney/presentation/expense_form/expense_form_screen.dart';
import 'package:offmoney/presentation/providers.dart';

import '../support/app_harness.dart';
import '../support/app_menu.dart';
import '../support/app_seeds.dart';
import '../support/backup_fixture.dart';

final List<Override> readOnly = [readOnlyProvider.overrideWithValue(true)];

void main() {
  testApp(
    'the open month has no add, close or new expense actions',
    (app) async {
      expect(find.byTooltip('Novo gasto'), findsNothing);
      expect(find.byTooltip('Adicionar em Gastos Fixos'), findsNothing);
      expect(find.text('Fechar mês'), findsNothing);
      expect(find.text('Condomínio'), findsOneWidget);
    },
    seed: seedRent,
    overrides: readOnly,
  );

  testApp(
    'tapping the income or an expense opens nothing',
    (app) async {
      await app.tap(find.text('Entrada Mensal').first);
      await app.tap(find.text('Condomínio'));

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(ExpenseFormScreen), findsNothing);
    },
    seed: seedRent,
    overrides: readOnly,
  );

  testApp('the menu keeps only Reserva, backup, theme and about', (
    app,
  ) async {
    await app.tap(find.byIcon(Icons.more_horiz_rounded));

    expect(find.text('Alterar mês de referência'), findsNothing);
    expect(find.text('Gerenciar cartões'), findsNothing);
    expect(find.text('Reserva'), findsOneWidget);
    expect(find.text('Exportar backup'), findsOneWidget);
    expect(find.text('Importar backup'), findsOneWidget);
    expect(find.text('Tema'), findsOneWidget);
    expect(find.text('Sobre'), findsOneWidget);
  }, overrides: readOnly);

  testApp(
    'importing a backup replaces the data shown',
    (app) async {
      app.files.fileToOpen = jsonEncode(validBackup());

      await choose(app, 'Importar backup');
      await app.tap(find.text('Substituir'));

      expect(find.text('Backup importado'), findsOneWidget);
      expect(find.text('Condomínio'), findsNothing);
      expect(find.text('TV'), findsOneWidget);
    },
    seed: seedRent,
    overrides: readOnly,
  );

  testApp('without the flag the month stays editable', (app) async {
    expect(find.byTooltip('Novo gasto'), findsOneWidget);
    expect(find.text('Fechar mês'), findsOneWidget);
  }, seed: seedRent);
}
