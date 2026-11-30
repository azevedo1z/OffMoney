import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/app_menu.dart';
import '../support/app_seeds.dart';

const contentWidth = 720.0;
const wideWindow = Size(1920, 1080);

Future<void> useWindow(AppHarness app, Size size) async {
  app.tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  await app.settle();
}

Rect screenOf(AppHarness app) => app.tester.getRect(find.byType(Scaffold).last);

void main() {
  testApp('a wide window keeps the month in a centered column', (app) async {
    await useWindow(app, wideWindow);

    final screen = screenOf(app);

    expect(screen.width, contentWidth);
    expect(screen.center.dx, wideWindow.width / 2);
    expect(find.text('Condomínio'), findsOneWidget);
  }, seed: seedRent);

  testApp('a wide window keeps other screens in the same column', (app) async {
    await useWindow(app, wideWindow);

    await app.tap(find.byTooltip('Histórico'));

    expect(screenOf(app).width, contentWidth);
  });

  testApp('a dialog dims the whole wide window', (app) async {
    await useWindow(app, wideWindow);

    await choose(app, 'Tema');

    final barrier = app.tester.getRect(find.byType(ModalBarrier).last);
    expect(barrier.width, wideWindow.width);
    expect(find.text('Claro'), findsOneWidget);
  });

  testApp('a phone uses the whole width', (app) async {
    await app.usePhoneScreen();

    expect(
      screenOf(app).width,
      AppHarness.phoneSize.width / AppHarness.phonePixelRatio,
    );
  });

  testApp('the add menu closes when the window is resized', (app) async {
    await useWindow(app, wideWindow);
    await app.tap(find.byTooltip('Novo gasto'));
    expect(find.text('Novo gasto fixo'), findsOneWidget);

    await useWindow(app, const Size(1000, 1080));

    expect(find.text('Novo gasto fixo'), findsNothing);
    expect(find.byIcon(Icons.add_rounded), findsOneWidget);
  });
}
