import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:offmoney/application/clock.dart';
import 'package:offmoney/data/drift_card_repository.dart';
import 'package:offmoney/data/drift_month_repository.dart';
import 'package:offmoney/data/drift_reserve_repository.dart';
import 'package:offmoney/data/offmoney_database.dart';
import 'package:offmoney/presentation/startup.dart';
import 'package:offmoney/presentation/theme/font_licenses.dart';
import 'package:offmoney/presentation/theme/theme_preference.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  if (kIsWeb) registerWebFontLicenses();
  runApp(
    await startApp(
      openRepositories: () {
        final database = OffMoneyDatabase(
          driftDatabase(
            name: 'gemify',
            web: DriftWebOptions(
              sqlite3Wasm: Uri.parse('sqlite3.wasm'),
              driftWorker: Uri.parse('drift_worker.js'),
            ),
          ),
        );
        return (
          months: DriftMonthRepository(database, clock: systemClock),
          cards: DriftCardRepository(database, clock: systemClock),
          reserve: DriftReserveRepository(database, clock: systemClock),
        );
      },
      openThemeModeStore: PreferencesThemeModeStore.open,
      clock: systemClock,
      readOnly: const bool.fromEnvironment('OFFMONEY_READ_ONLY'),
    ),
  );
}
