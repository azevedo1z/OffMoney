import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:offmoney/application/month_actions.dart';
import 'package:offmoney/application/month_repository.dart';
import 'package:offmoney/domain/money.dart';
import 'package:offmoney/domain/month.dart';
import 'package:offmoney/domain/month_closing.dart';
import 'package:offmoney/domain/reference_month.dart';
import 'package:offmoney/presentation/l10n/generated/app_localizations.dart';
import 'package:offmoney/presentation/providers.dart';
import 'package:offmoney/presentation/reserve/reserve_dialog.dart';
import 'package:offmoney/presentation/shared/action_row.dart';
import 'package:offmoney/presentation/shared/failure.dart';
import 'package:offmoney/presentation/shared/formatters.dart';
import 'package:offmoney/presentation/shared/grouped_section.dart';
import 'package:offmoney/presentation/shared/labels.dart';
import 'package:offmoney/presentation/shared/money_field.dart';
import 'package:offmoney/presentation/shared/money_input.dart';
import 'package:offmoney/presentation/shared/navigation.dart';
import 'package:offmoney/presentation/shared/reference_picker.dart';
import 'package:offmoney/presentation/theme/metrics.dart';

typedef _Closing = ({Month month, Money reserve});

class CloseMonthScreen extends ConsumerStatefulWidget {
  const CloseMonthScreen({super.key});

  @override
  ConsumerState<CloseMonthScreen> createState() => _CloseMonthScreenState();
}

class _CloseMonthScreenState extends ConsumerState<CloseMonthScreen> {
  final _income = TextEditingController();
  ReferenceMonth? _newReference;
  _Closing? _closingSnapshot;

  static const Set<CloseError> _blockingErrors = {
    CloseError.monthNotOpen,
    CloseError.incomeMissing,
    CloseError.invalidExpenses,
    CloseError.reserveInsufficient,
    CloseError.reserveAboveMax,
  };

  bool get _closing => _closingSnapshot != null;

  @override
  void dispose() {
    _income.dispose();
    super.dispose();
  }

  CloseOutcome _outcome(PrepareClose prepare, _Closing closing) => prepare(
    closing.month,
    reserve: closing.reserve,
    newReference: _newReference,
    newIncome: parseMoneyInput(_income.text),
  );

  ReferenceMonth _referenceFor(Month month) =>
      _newReference ?? ref.read(prepareCloseProvider).defaultReference(month);

  Future<void> _pickReference(Month month) async {
    final l10n = AppLocalizations.of(context);
    final picked = await pickReference(
      context,
      title: l10n.nextReference,
      confirmLabel: l10n.choose,
      initial: _referenceFor(month),
      window: ref.read(prepareCloseProvider).window(month),
    );
    if (picked != null && mounted) setState(() => _newReference = picked);
  }

  Future<void> _confirm(_Closing closing) async {
    final plan = switch (_outcome(ref.read(prepareCloseProvider), closing)) {
      ClosePlanned(:final plan) => plan,
      CloseRejected() => null,
    };
    if (plan == null || _closing) return;
    setState(() => _closingSnapshot = closing);
    final closed = await _monthClosed(plan);
    if (!mounted) return;
    if (closed) {
      popIfCurrent(context);
    } else {
      setState(() => _closingSnapshot = null);
    }
  }

  Future<bool> _monthClosed(ClosePlan plan) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(confirmCloseProvider).call(plan);
      return true;
    } on CloseConflictException {
      messenger.showSnackBar(SnackBar(content: Text(l10n.closeConflict)));
      return true;
    } on Exception catch (error, stack) {
      reportFailure(messenger, l10n.actionFailed, error, stack);
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final watched = _loaded(
      ref.watch(openMonthProvider).valueOrNull,
      ref.watch(reserveProvider).valueOrNull,
    );
    final prepare = ref.watch(prepareCloseProvider);
    final closing = _closingSnapshot ?? watched;
    return PopScope(
      canPop: !_closing,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            closing == null
                ? l10n.closeMonth
                : l10n.closeTitle(
                    formatReference(closing.month.reference, l10n),
                  ),
          ),
        ),
        body: closing == null
            ? const Center(child: CircularProgressIndicator())
            : switch (_outcome(prepare, closing)) {
                final CloseRejected rejection
                    when rejection.errors.any(_blockingErrors.contains) =>
                  _blocked(closing, rejection, l10n),
                final outcome => _form(closing, outcome, l10n),
              },
      ),
    );
  }

  static _Closing? _loaded(Month? month, Money? reserve) =>
      month == null || reserve == null
      ? null
      : (month: month, reserve: reserve);

  Widget _blocked(
    _Closing closing,
    CloseRejected rejection,
    AppLocalizations l10n,
  ) {
    final (:month, :reserve) = closing;
    final balance = formatMoney(month.summary.balance ?? Money.zero);
    final insufficient = rejection.errors.contains(
      CloseError.reserveInsufficient,
    );
    final aboveMax = rejection.errors.contains(CloseError.reserveAboveMax);
    final problemIcon = Icon(
      Icons.error_outline_rounded,
      color: Theme.of(context).colorScheme.error,
    );
    return ListView(
      padding: const EdgeInsets.only(top: Metrics.inset),
      children: [
        GroupedSection(
          children: [
            if (rejection.errors.contains(CloseError.incomeMissing))
              ListTile(leading: problemIcon, title: Text(l10n.incomeRequired)),
            for (final entry in month.entries)
              if (rejection.invalidEntries[entry.id] case final errors?)
                ListTile(
                  leading: problemIcon,
                  title: Text(entry.expense.name),
                  subtitle: Text(
                    [
                      for (final error in errors)
                        expenseErrorMessage(error, l10n),
                    ].join(l10n.listSeparator),
                  ),
                ),
            if (insufficient)
              ListTile(
                leading: problemIcon,
                title: Text(l10n.closeReserveInsufficient),
                subtitle: Text(
                  l10n.closeReserveInsufficientDetail(
                    balance,
                    formatMoney(reserve),
                  ),
                ),
              ),
            if (aboveMax)
              ListTile(
                leading: problemIcon,
                title: Text(l10n.closeReserveAboveMax),
                subtitle: Text(
                  l10n.closeReserveAboveMaxDetail(
                    formatMoney(reserve),
                    balance,
                    formatMoney(Money.max),
                  ),
                ),
              ),
          ],
        ),
        if (insufficient || aboveMax)
          GroupedSection(
            children: [
              ActionRow(
                label: l10n.editReserve,
                onTap: () => editReserve(context, current: reserve),
              ),
            ],
          ),
      ],
    );
  }

  Widget _form(_Closing closing, CloseOutcome outcome, AppLocalizations l10n) {
    final month = closing.month;
    final scheme = Theme.of(context).colorScheme;
    final plan = switch (outcome) {
      ClosePlanned(:final plan) => plan,
      CloseRejected() => null,
    };
    final errors = switch (outcome) {
      CloseRejected(:final errors) => errors,
      ClosePlanned() => const <CloseError>{},
    };
    final keptIncome = month.income ?? Money.zero;
    return ListView(
      padding: const EdgeInsets.only(top: Metrics.inset),
      children: [
        GroupedSection(
          header: Text(l10n.closeNewMonth),
          footer: plan == null
              ? null
              : Text(
                  plan.incomeKept
                      ? l10n.closeIncomeKept(formatMoney(plan.newIncome))
                      : l10n.closeIncomeInformed(formatMoney(plan.newIncome)),
                  key: const Key('newIncomeLine'),
                ),
          children: [
            ListTile(
              enabled: !_closing,
              title: Text(l10n.referenceLabel),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    formatReference(_referenceFor(month), l10n),
                    style: TextStyle(color: scheme.primary),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
              onTap: () => _pickReference(month),
            ),
            MoneyField(
              controller: _income,
              label: l10n.closeNewIncome,
              hint: formatMoney(keptIncome),
              errorText: errors.contains(CloseError.newIncomeOutOfRange)
                  ? l10n.errorAmountAboveMax
                  : null,
              enabled: !_closing,
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
        if (plan != null) ..._preview(closing, plan, l10n),
      ],
    );
  }

  List<Widget> _preview(
    _Closing closing,
    ClosePlan plan,
    AppLocalizations l10n,
  ) {
    final summary = plan.closingSummary;
    return [
      GroupedSection(
        children: [
          _line(
            l10n.closeVariablesCleared,
            l10n.countAndTotal(
              l10n.itemCount(plan.clearedVariables.length),
              formatMoney(summary.variableTotal),
            ),
          ),
          _line(
            l10n.closeFixedKept,
            l10n.countAndTotal(
              l10n.itemCount(plan.keptFixed.length),
              formatMoney(summary.fixedTotal),
            ),
          ),
        ],
      ),
      if (plan.advancing.isNotEmpty)
        GroupedSection(
          header: Text(l10n.closeInstallmentsAdvancing),
          children: [
            for (final step in plan.advancing)
              _line(
                step.from.name,
                l10n.closeInstallmentStep(
                  installmentCounter(step.from),
                  installmentCounter(step.to),
                ),
              ),
          ],
        ),
      if (plan.finishing.isNotEmpty)
        GroupedSection(
          header: Text(l10n.closeInstallmentsFinishing),
          children: [
            for (final installment in plan.finishing)
              _line(installment.name, installmentCounter(installment)),
          ],
        ),
      GroupedSection(
        children: [
          _line(
            l10n.closeClosingBalance,
            formatMoney(summary.balance ?? Money.zero),
          ),
          _reserveLine(plan, l10n),
        ],
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(
          Metrics.inset,
          0,
          Metrics.inset,
          Metrics.sectionGap,
        ),
        child: FilledButton(
          onPressed: _closing ? null : () => _confirm(closing),
          child: Text(l10n.closeMonth),
        ),
      ),
    ];
  }

  Widget _line(String title, String value) => ListTile(
    title: LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          Expanded(child: Text(title)),
          const SizedBox(width: Metrics.inset),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth / 2),
            child: Text(value, textAlign: TextAlign.end),
          ),
        ],
      ),
    ),
  );

  Widget _reserveLine(ClosePlan plan, AppLocalizations l10n) => ListTile(
    title: Row(
      children: [
        Text(l10n.reserveTitle),
        const SizedBox(width: Metrics.inset),
        Expanded(
          child: Wrap(
            alignment: WrapAlignment.end,
            spacing: Metrics.inlineGap,
            children: [
              Text(
                l10n.closeReserveFrom(formatMoney(plan.reserveBefore)),
                textAlign: TextAlign.end,
              ),
              Text(formatMoney(plan.reserveAfter), textAlign: TextAlign.end),
            ],
          ),
        ),
      ],
    ),
  );
}
