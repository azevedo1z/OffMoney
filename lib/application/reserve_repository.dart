import 'package:offmoney/domain/money.dart';

abstract interface class ReserveRepository {
  Stream<Money> watchReserve();

  Future<void> setReserve(Money reserve);
}
