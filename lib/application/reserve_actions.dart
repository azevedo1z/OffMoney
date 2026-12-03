import 'package:offmoney/application/rejections.dart';
import 'package:offmoney/application/reserve_repository.dart';
import 'package:offmoney/domain/money.dart';
import 'package:offmoney/domain/reserve_rules.dart';

final class SetReserve {
  const SetReserve(this._repository);

  final ReserveRepository _repository;

  Future<void> call(Money reserve) async {
    if (!ReserveRules.accepts(reserve)) throw InvalidReserveException(reserve);
    await _repository.setReserve(reserve);
  }
}
