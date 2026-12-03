import 'package:drift/drift.dart';
import 'package:offmoney/data/offmoney_database.dart';
import 'package:offmoney/domain/money.dart';

abstract final class ReserveRows {
  static const _id = 1;

  static Stream<Money> watch(OffMoneyDatabase db) =>
      _single(db).watchSingle().map(_moneyOf);

  static Future<Money> read(OffMoneyDatabase db) async =>
      _moneyOf(await _single(db).getSingle());

  static Future<int> replace(
    OffMoneyDatabase db, {
    required Money from,
    required Money to,
  }) =>
      (db.update(db.reserves)..where(
            (row) => row.id.equals(_id) & row.amountCents.equals(from.cents),
          ))
          .write(ReservesCompanion(amountCents: Value(to.cents)));

  static SimpleSelectStatement<$ReservesTable, ReserveRow> _single(
    OffMoneyDatabase db,
  ) => db.select(db.reserves)..where((row) => row.id.equals(_id));

  static Money _moneyOf(ReserveRow row) => Money(row.amountCents);
}
