import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:offmoney/domain/month.dart';
import 'package:offmoney/domain/payment_card.dart';
import 'package:offmoney/presentation/l10n/generated/app_localizations.dart';

class MonthLoader extends StatelessWidget {
  const MonthLoader({
    required this.month,
    required this.cards,
    required this.builder,
    super.key,
  });

  final AsyncValue<Month> month;
  final AsyncValue<Map<int, PaymentCard>> cards;
  final Widget Function(Month month, Map<int, PaymentCard> cards) builder;

  @override
  Widget build(BuildContext context) => switch ((month, cards)) {
    (AsyncData(value: final month), AsyncData(value: final cards)) => builder(
      month,
      cards,
    ),
    (AsyncError(), _) || (_, AsyncError()) => Scaffold(
      appBar: AppBar(),
      body: Center(child: Text(AppLocalizations.of(context).loadFailed)),
    ),
    _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
  };
}
