import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:offmoney/domain/expense.dart';
import 'package:offmoney/domain/expense_entry.dart';
import 'package:offmoney/domain/expense_query.dart';
import 'package:offmoney/domain/month.dart';
import 'package:offmoney/domain/payment_card.dart';
import 'package:offmoney/presentation/l10n/generated/app_localizations.dart';
import 'package:offmoney/presentation/providers.dart';
import 'package:offmoney/presentation/shared/add_expense_button.dart';
import 'package:offmoney/presentation/shared/month_view.dart';

final class MonthEditing {
  const MonthEditing({
    required this.onEditIncome,
    required this.onAdd,
    required this.onEdit,
    required this.onClose,
  });

  final VoidCallback onEditIncome;
  final ValueChanged<ExpenseCategory> onAdd;
  final ValueChanged<ExpenseEntry> onEdit;
  final VoidCallback onClose;
}

class MonthScaffold extends ConsumerStatefulWidget {
  const MonthScaffold({
    required this.month,
    required this.cards,
    required this.actions,
    this.editing,
    super.key,
  });

  final Month month;
  final Map<int, PaymentCard> cards;
  final List<Widget> actions;
  final MonthEditing? editing;

  @override
  ConsumerState<MonthScaffold> createState() => _MonthScaffoldState();
}

class _MonthScaffoldState extends ConsumerState<MonthScaffold> {
  bool _searching = false;
  ExpenseQuery _query = ExpenseQuery.none;

  @override
  Widget build(BuildContext context) {
    final filtering = _query.isActive;
    final editing = widget.editing;
    return PopScope(
      canPop: !_searching,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        appBar: _searching ? _searchBar(context) : _monthBar(context),
        body: MonthView(
          month: widget.month,
          cards: widget.cards,
          orders: ref.watch(expenseOrdersProvider),
          onOrder: ref.read(expenseOrdersProvider.notifier).choose,
          onEditIncome: editing?.onEditIncome,
          onAdd: filtering ? null : editing?.onAdd,
          onEdit: editing?.onEdit,
          onClose: filtering ? null : editing?.onClose,
          query: _query,
        ),
        floatingActionButton: filtering || editing == null
            ? null
            : AddExpenseButton(onPick: editing.onAdd),
        bottomNavigationBar: filtering
            ? null
            : AuditBar(summary: widget.month.summary),
      ),
    );
  }

  AppBar _monthBar(BuildContext context) => AppBar(
    actions: [
      IconButton(
        tooltip: AppLocalizations.of(context).search,
        onPressed: () => setState(() => _searching = true),
        icon: const Icon(Icons.search_rounded),
      ),
      ...widget.actions,
    ],
  );

  AppBar _searchBar(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppBar(
      leading: IconButton(
        tooltip: l10n.closeSearch,
        onPressed: _close,
        icon: const Icon(Icons.arrow_back_rounded),
      ),
      title: TextField(
        autofocus: true,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: l10n.searchHint,
          contentPadding: EdgeInsets.zero,
        ),
        onChanged: (text) => setState(() => _query = ExpenseQuery(text)),
      ),
      actions: [
        IconButton(
          tooltip: l10n.closeSearch,
          onPressed: _close,
          icon: const Icon(Icons.close_rounded),
        ),
      ],
    );
  }

  void _close() => setState(() {
    _searching = false;
    _query = ExpenseQuery.none;
  });
}
