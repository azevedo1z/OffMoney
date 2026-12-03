import 'package:offmoney/domain/money.dart';

abstract final class ReserveRules {
  static bool accepts(Money reserve) =>
      !reserve.isNegative && reserve <= Money.max;
}
