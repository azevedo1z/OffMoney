import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:offmoney/application/rejections.dart';
import 'package:offmoney/domain/month.dart';
import 'package:offmoney/domain/payment_card.dart';
import 'package:offmoney/presentation/backup/backup_actions.dart';
import 'package:offmoney/presentation/cards/cards_screen.dart';
import 'package:offmoney/presentation/close_month/close_month_screen.dart';
import 'package:offmoney/presentation/expense_form/expense_form_screen.dart';
import 'package:offmoney/presentation/history/history_screen.dart';
import 'package:offmoney/presentation/l10n/generated/app_localizations.dart';
import 'package:offmoney/presentation/month/income_dialog.dart';
import 'package:offmoney/presentation/providers.dart';
import 'package:offmoney/presentation/reserve/reserve_screen.dart';
import 'package:offmoney/presentation/shared/failure.dart';
import 'package:offmoney/presentation/shared/month_loader.dart';
import 'package:offmoney/presentation/shared/month_scaffold.dart';
import 'package:offmoney/presentation/shared/reference_picker.dart';
import 'package:offmoney/presentation/shared/share_month_button.dart';
import 'package:offmoney/presentation/theme/theme_picker.dart';

class MonthScreen extends ConsumerWidget {
  const MonthScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MonthLoader(
    month: ref.watch(openMonthProvider),
    cards: ref.watch(cardsByIdProvider),
    builder: (month, cards) => _OpenMonthPage(month: month, cards: cards),
  );
}

enum _MenuAction {
  changeReference(edits: true),
  manageCards(edits: true),
  reserve(edits: false),
  exportBackup(edits: false),
  importBackup(edits: false),
  theme(edits: false),
  about(edits: false)
  ;

  const _MenuAction({required this.edits});

  final bool edits;
}

class _OpenMonthPage extends ConsumerWidget {
  const _OpenMonthPage({required this.month, required this.cards});

  final Month month;
  final Map<int, PaymentCard> cards;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final editable = !ref.watch(readOnlyProvider);
    return MonthScaffold(
      key: ValueKey(month.id),
      month: month,
      cards: cards,
      editing: editable ? _editing(context) : null,
      actions: [
        IconButton(
          tooltip: l10n.history,
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const HistoryScreen()),
          ),
          icon: const Icon(Icons.history_rounded),
        ),
        ShareMonthButton(month: month, cards: cards),
        PopupMenuButton<_MenuAction>(
          icon: const Icon(Icons.more_horiz_rounded),
          onSelected: (action) => switch (action) {
            _MenuAction.changeReference => _changeReference(context, ref),
            _MenuAction.manageCards => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const CardsScreen()),
            ),
            _MenuAction.reserve => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ReserveScreen()),
            ),
            _MenuAction.exportBackup => exportBackup(context, ref),
            _MenuAction.importBackup => importBackup(context, ref),
            _MenuAction.theme => _pickTheme(context, ref),
            _MenuAction.about => showAboutDialog(
              context: context,
              applicationName: l10n.appTitle,
              applicationLegalese: l10n.aboutDisclaimer,
            ),
          },
          itemBuilder: (_) => [
            for (final action in _MenuAction.values)
              if (editable || !action.edits)
                PopupMenuItem(value: action, child: Text(_label(action, l10n))),
          ],
        ),
      ],
    );
  }

  MonthEditing _editing(BuildContext context) => MonthEditing(
    onEditIncome: () => editIncome(context, current: month.income),
    onAdd: (category) => openExpenseForm(context, category),
    onEdit: (entry) =>
        openExpenseForm(context, entry.expense.category, entry: entry),
    onClose: () => Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const CloseMonthScreen()),
    ),
  );

  String _label(_MenuAction action, AppLocalizations l10n) => switch (action) {
    _MenuAction.changeReference => l10n.changeReference,
    _MenuAction.manageCards => l10n.manageCards,
    _MenuAction.reserve => l10n.reserveTitle,
    _MenuAction.exportBackup => l10n.exportBackup,
    _MenuAction.importBackup => l10n.importBackup,
    _MenuAction.theme => l10n.theme,
    _MenuAction.about => l10n.about,
  };

  Future<void> _pickTheme(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = AppLocalizations.of(context).actionFailed;
    final themeMode = ref.read(themeModeProvider.notifier);
    final picked = await pickThemeMode(
      context,
      initial: ref.read(themeModeProvider),
    );
    if (picked == null) return;
    await guarded(messenger, failed, () => themeMode.select(picked));
  }

  Future<void> _changeReference(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final changeReference = ref.read(changeOpenReferenceProvider);
    await guarded(messenger, l10n.actionFailed, () async {
      try {
        final window = await changeReference.window();
        if (!context.mounted) return;
        final picked = await pickReference(
          context,
          title: l10n.changeReference,
          confirmLabel: l10n.save,
          initial: month.reference,
          window: window,
        );
        if (picked == null || picked == month.reference) return;
        await changeReference(picked);
      } on InvalidReferenceException {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.referenceUnavailable)),
        );
      }
    });
  }
}
