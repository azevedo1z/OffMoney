import 'package:flutter/material.dart';
import 'package:offmoney/application/rejections.dart';
import 'package:offmoney/domain/money.dart';
import 'package:offmoney/presentation/l10n/generated/app_localizations.dart';
import 'package:offmoney/presentation/providers.dart';
import 'package:offmoney/presentation/shared/money_dialog.dart';

Future<void> editReserve(BuildContext context, {required Money current}) {
  final l10n = AppLocalizations.of(context);
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => MoneyDialog<InvalidReserveException>(
      title: l10n.reserveTitle,
      initial: current,
      requiredMessage: l10n.reserveRequired,
      save: (ref, amount) => ref.read(setReserveProvider)(amount),
    ),
  );
}
