import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offmoney/presentation/providers.dart';
import 'package:offmoney/presentation/shared/share_target.dart';

import '../support/app_harness.dart';
import '../support/app_seeds.dart';

final List<Override> inBrowser = [
  shareTargetProvider.overrideWithValue(ShareTarget.clipboard),
];

final Finder shareButton = find.byTooltip('Compartilhar');
final Finder copyButton = find.byTooltip('Copiar resumo');

List<String> watchClipboard(WidgetTester tester) {
  final copied = <String>[];
  final messenger = tester.binding.defaultBinaryMessenger
    ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        final arguments = call.arguments as Map<Object?, Object?>;
        copied.add(arguments['text']! as String);
      }
      return null;
    });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return copied;
}

void main() {
  testApp('on the phone the month offers sharing, not copying', (app) async {
    expect(shareButton, findsOneWidget);
    expect(copyButton, findsNothing);
  });

  testApp(
    'in the browser the month summary is copied instead of shared',
    (app) async {
      final copied = watchClipboard(app.tester);

      await app.tap(copyButton);

      expect(shareButton, findsNothing);
      expect(copied.single, contains('Condomínio'));
      expect(find.text('Resumo copiado'), findsOneWidget);
    },
    seed: seedRent,
    overrides: inBrowser,
  );

  testApp(
    'in the browser a closed month is copied too',
    (app) async {
      final copied = watchClipboard(app.tester);
      await app.tap(find.byTooltip('Histórico'));
      await app.tap(find.text('nov/2026'));

      await app.tap(copyButton);

      expect(copied.single, contains('nov/2026'));
    },
    seed: closeNovember,
    overrides: inBrowser,
  );
}
