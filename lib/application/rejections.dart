import 'package:offmoney/domain/card_rules.dart';
import 'package:offmoney/domain/expense_rules.dart';
import 'package:offmoney/domain/money.dart';
import 'package:offmoney/domain/reference_month.dart';

final class InvalidExpenseException implements Exception {
  const InvalidExpenseException(this.errors);

  final Set<ExpenseError> errors;

  @override
  String toString() => 'Invalid expense: $errors';
}

final class InvalidCardException implements Exception {
  const InvalidCardException(this.errors);

  final Set<CardError> errors;

  @override
  String toString() => 'Invalid card: $errors';
}

final class InvalidIncomeException implements Exception {
  const InvalidIncomeException(this.income);

  final Money income;

  @override
  String toString() => 'Invalid income: $income';
}

final class InvalidReserveException implements Exception {
  const InvalidReserveException(this.reserve);

  final Money reserve;

  @override
  String toString() => 'Invalid Reserva: $reserve';
}

final class InvalidReferenceException implements Exception {
  const InvalidReferenceException(this.reference);

  final ReferenceMonth reference;

  @override
  String toString() => 'Reference $reference is outside the allowed window';
}
