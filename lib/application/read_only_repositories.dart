import 'package:offmoney/application/backup/backup_snapshot.dart';
import 'package:offmoney/application/card_repository.dart';
import 'package:offmoney/application/month_repository.dart';
import 'package:offmoney/application/reserve_repository.dart';
import 'package:offmoney/domain/card_color.dart';
import 'package:offmoney/domain/expense.dart';
import 'package:offmoney/domain/money.dart';
import 'package:offmoney/domain/month.dart';
import 'package:offmoney/domain/month_closing.dart';
import 'package:offmoney/domain/payment_card.dart';
import 'package:offmoney/domain/reference_month.dart';

final class ReadOnlyException implements Exception {
  const ReadOnlyException();

  @override
  String toString() => 'This copy of the data is read-only';
}

final class ReadOnlyMonthRepository implements MonthRepository {
  const ReadOnlyMonthRepository(this._months);

  final MonthRepository _months;

  @override
  Stream<Month> watchOpenMonth() => _months.watchOpenMonth();

  @override
  Stream<Month> watchMonth(int id) => _months.watchMonth(id);

  @override
  Stream<List<MonthOverview>> watchClosedMonths() =>
      _months.watchClosedMonths();

  @override
  Future<Month> openMonth() => _months.openMonth();

  @override
  Future<ReferenceMonth?> latestClosedReference() =>
      _months.latestClosedReference();

  @override
  Future<List<String>> usedNames(ExpenseCategory category) =>
      _months.usedNames(category);

  @override
  Future<void> ensureOpenMonth(ReferenceMonth reference) =>
      _months.ensureOpenMonth(reference);

  @override
  Future<BackupSnapshot> snapshot() => _months.snapshot();

  @override
  Future<void> replaceAll(BackupSnapshot snapshot) =>
      _months.replaceAll(snapshot);

  @override
  Future<void> setIncome(Money income) => _refuse();

  @override
  Future<void> setOpenReference(ReferenceMonth reference) => _refuse();

  @override
  Future<void> addExpense(Expense expense) => _refuse();

  @override
  Future<void> updateExpense(int id, Expense expense) => _refuse();

  @override
  Future<void> deleteExpense(int id) => _refuse();

  @override
  Future<void> applyClose(ClosePlan plan) => _refuse();
}

final class ReadOnlyCardRepository implements CardRepository {
  const ReadOnlyCardRepository(this._cards);

  final CardRepository _cards;

  @override
  Stream<List<PaymentCard>> watchCards() => _cards.watchCards();

  @override
  Future<List<PaymentCard>> cards() => _cards.cards();

  @override
  Future<void> addCard({required String name, required CardColor color}) =>
      _refuse();

  @override
  Future<void> updateCard(
    int id, {
    required String name,
    required CardColor color,
  }) => _refuse();

  @override
  Future<void> archiveCard(int id) => _refuse();
}

final class ReadOnlyReserveRepository implements ReserveRepository {
  const ReadOnlyReserveRepository(this._reserve);

  final ReserveRepository _reserve;

  @override
  Stream<Money> watchReserve() => _reserve.watchReserve();

  @override
  Future<void> setReserve(Money reserve) => _refuse();
}

Future<void> _refuse() => Future.error(const ReadOnlyException());
