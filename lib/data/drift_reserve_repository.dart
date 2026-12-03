import 'dart:convert';

import 'package:offmoney/application/change_log_entry.dart';
import 'package:offmoney/application/clock.dart';
import 'package:offmoney/application/reserve_repository.dart';
import 'package:offmoney/data/change_log_writer.dart';
import 'package:offmoney/data/offmoney_database.dart';
import 'package:offmoney/data/reserve_rows.dart';
import 'package:offmoney/domain/money.dart';

final class DriftReserveRepository implements ReserveRepository {
  DriftReserveRepository(this._db, {required Clock clock})
    : _log = ChangeLogWriter(_db, clock);

  final OffMoneyDatabase _db;
  final ChangeLogWriter _log;

  @override
  Stream<Money> watchReserve() => ReserveRows.watch(_db);

  @override
  Future<void> setReserve(Money reserve) => _db.transaction(() async {
    final before = await ReserveRows.read(_db);
    await ReserveRows.replace(_db, from: before, to: reserve);
    await _log(
      ChangeAction.reserveSet,
      monthId: null,
      entityId: null,
      before: _reserveJson(before),
      after: _reserveJson(reserve),
    );
  });

  static String _reserveJson(Money reserve) =>
      jsonEncode({'reserveCents': reserve.cents});
}
