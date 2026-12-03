import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:offmoney/domain/money.dart';
import 'package:offmoney/presentation/l10n/generated/app_localizations.dart';
import 'package:offmoney/presentation/shared/failure.dart';
import 'package:offmoney/presentation/shared/money_field.dart';
import 'package:offmoney/presentation/shared/money_input.dart';
import 'package:offmoney/presentation/shared/navigation.dart';

typedef SaveMoney = Future<void> Function(WidgetRef ref, Money amount);

class MoneyDialog<R extends Exception> extends ConsumerStatefulWidget {
  const MoneyDialog({
    required this.title,
    required this.initial,
    required this.requiredMessage,
    required this.save,
    super.key,
  });

  final String title;
  final Money? initial;
  final String requiredMessage;
  final SaveMoney save;

  @override
  ConsumerState<MoneyDialog<R>> createState() => _MoneyDialogState<R>();
}

class _MoneyDialogState<R extends Exception>
    extends ConsumerState<MoneyDialog<R>> {
  late final _controller = TextEditingController(
    text: moneyInputText(widget.initial),
  );
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final amount = parseMoneyInput(_controller.text);
    if (amount == null) {
      setState(() => _error = widget.requiredMessage);
      return;
    }
    setState(() => _saving = true);
    String? error;
    var saved = false;
    try {
      await widget.save(ref, amount);
      saved = true;
    } on R {
      error = l10n.errorAmountAboveMax;
    } on Exception catch (failure, stack) {
      reportFailure(messenger, l10n.actionFailed, failure, stack);
    } finally {
      if (!saved && mounted) {
        setState(() {
          _saving = false;
          _error = error;
        });
      }
    }
    if (!saved || !mounted) return;
    popIfCurrent(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: Text(widget.title),
        content: Card(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: MoneyField(
            controller: _controller,
            errorText: _error,
            autofocus: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.of(context).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }
}
