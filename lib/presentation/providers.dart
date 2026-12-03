import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:offmoney/application/backup/backup_actions.dart';
import 'package:offmoney/application/card_actions.dart';
import 'package:offmoney/application/card_repository.dart';
import 'package:offmoney/application/clock.dart';
import 'package:offmoney/application/month_actions.dart';
import 'package:offmoney/application/month_repository.dart';
import 'package:offmoney/application/reserve_actions.dart';
import 'package:offmoney/application/reserve_repository.dart';
import 'package:offmoney/domain/calendar_date.dart';
import 'package:offmoney/domain/expense.dart';
import 'package:offmoney/domain/expense_order.dart';
import 'package:offmoney/domain/money.dart';
import 'package:offmoney/domain/month.dart';
import 'package:offmoney/domain/payment_card.dart';
import 'package:offmoney/presentation/backup/backup_files.dart';
import 'package:offmoney/presentation/shared/share_target.dart';
import 'package:offmoney/presentation/theme/theme_preference.dart';

final Provider<Clock> clockProvider = Provider((ref) => systemClock);

final Provider<bool> readOnlyProvider = Provider((ref) => false);

final Provider<ShareTarget> shareTargetProvider = Provider(
  (ref) => kIsWeb ? ShareTarget.clipboard : ShareTarget.shareSheet,
);

final Provider<MonthRepository> monthRepositoryProvider = Provider(
  (ref) => throw UnimplementedError('Provide the repository at startup'),
);

final Provider<CardRepository> cardRepositoryProvider = Provider(
  (ref) => throw UnimplementedError('Provide the card repository at startup'),
);

final Provider<ReserveRepository> reserveRepositoryProvider = Provider(
  (ref) =>
      throw UnimplementedError('Provide the Reserva repository at startup'),
);

final Provider<CalendarDate Function()> todayProvider = Provider((ref) {
  final clock = ref.watch(clockProvider);
  return () => todayFrom(clock);
});

final StreamProvider<Month> openMonthProvider = StreamProvider(
  (ref) => ref.watch(monthRepositoryProvider).watchOpenMonth(),
);

final AutoDisposeStreamProviderFamily<Month, int> monthProvider = StreamProvider
    .autoDispose
    .family<Month, int>(
      (ref, id) => ref.watch(monthRepositoryProvider).watchMonth(id),
    );

final AutoDisposeStreamProvider<List<MonthOverview>> closedMonthsProvider =
    StreamProvider.autoDispose(
      (ref) => ref.watch(monthRepositoryProvider).watchClosedMonths(),
    );

final AutoDisposeFutureProviderFamily<List<String>, ExpenseCategory>
usedNamesProvider = FutureProvider.autoDispose
    .family<List<String>, ExpenseCategory>(
      (ref, category) => ref.watch(monthRepositoryProvider).usedNames(category),
    );

final StreamProvider<List<PaymentCard>> cardsProvider = StreamProvider(
  (ref) => ref.watch(cardRepositoryProvider).watchCards(),
);

final StreamProvider<Money> reserveProvider = StreamProvider(
  (ref) => ref.watch(reserveRepositoryProvider).watchReserve(),
);

final Provider<AsyncValue<List<PaymentCard>>> activeCardsProvider = Provider(
  (ref) => ref
      .watch(cardsProvider)
      .whenData(
        (cards) => [
          for (final card in cards)
            if (!card.isArchived) card,
        ],
      ),
);

final Provider<AsyncValue<Map<int, PaymentCard>>> cardsByIdProvider = Provider(
  (ref) => ref
      .watch(cardsProvider)
      .whenData((cards) => {for (final card in cards) card.id: card}),
);

final Provider<SetIncome> setIncomeProvider = Provider(
  (ref) => SetIncome(ref.watch(monthRepositoryProvider)),
);

final Provider<SetReserve> setReserveProvider = Provider(
  (ref) => SetReserve(ref.watch(reserveRepositoryProvider)),
);

final Provider<CheckExpense> checkExpenseProvider = Provider(
  (ref) => CheckExpense(
    ref.watch(monthRepositoryProvider),
    ref.watch(clockProvider),
  ),
);

final Provider<SaveExpense> saveExpenseProvider = Provider(
  (ref) =>
      SaveExpense(ref.watch(monthRepositoryProvider), ref.watch(clockProvider)),
);

final Provider<DeleteExpense> deleteExpenseProvider = Provider(
  (ref) => DeleteExpense(ref.watch(monthRepositoryProvider)),
);

final Provider<ChangeOpenReference> changeOpenReferenceProvider = Provider(
  (ref) => ChangeOpenReference(
    ref.watch(monthRepositoryProvider),
    ref.watch(clockProvider),
  ),
);

final Provider<PrepareClose> prepareCloseProvider = Provider(
  (ref) => PrepareClose(ref.watch(clockProvider)),
);

final Provider<ConfirmClose> confirmCloseProvider = Provider(
  (ref) => ConfirmClose(ref.watch(monthRepositoryProvider)),
);

final Provider<SaveCard> saveCardProvider = Provider(
  (ref) => SaveCard(ref.watch(cardRepositoryProvider)),
);

final Provider<ArchiveCard> archiveCardProvider = Provider(
  (ref) => ArchiveCard(ref.watch(cardRepositoryProvider)),
);

final Provider<ExportBackup> exportBackupProvider = Provider(
  (ref) => ExportBackup(
    ref.watch(monthRepositoryProvider),
    ref.watch(clockProvider),
  ),
);

final Provider<BackupFiles> backupFilesProvider = Provider(
  (ref) => kIsWeb ? const DownloadBackupFiles() : const PickerBackupFiles(),
);

final Provider<ImportBackup> importBackupProvider = Provider(
  (ref) => ImportBackup(
    ref.watch(monthRepositoryProvider),
    ref.watch(clockProvider),
  ),
);

final Provider<ThemeModeStore> themeModeStoreProvider = Provider(
  (ref) => throw UnimplementedError('Provide the theme store at startup'),
);

final NotifierProvider<
  ExpenseOrdersNotifier,
  Map<ExpenseCategory, ExpenseOrder>
>
expenseOrdersProvider = NotifierProvider(ExpenseOrdersNotifier.new);

final class ExpenseOrdersNotifier
    extends Notifier<Map<ExpenseCategory, ExpenseOrder>> {
  @override
  Map<ExpenseCategory, ExpenseOrder> build() => const {};

  void choose(ExpenseOrder order) =>
      state = Map.unmodifiable({...state, order.category: order});
}

final NotifierProvider<ThemeModeNotifier, ThemeMode> themeModeProvider =
    NotifierProvider(ThemeModeNotifier.new);

final class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.watch(themeModeStoreProvider).read();

  Future<void> select(ThemeMode mode) async {
    final previous = state;
    state = mode;
    try {
      await ref.read(themeModeStoreProvider).write(mode);
    } on Object {
      state = previous;
      rethrow;
    }
  }
}
