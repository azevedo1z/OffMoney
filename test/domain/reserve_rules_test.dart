import 'package:flutter_test/flutter_test.dart';
import 'package:offmoney/domain/money.dart';
import 'package:offmoney/domain/reserve_rules.dart';

void main() {
  test('the Reserva goes from zero up to the cap', () {
    expect(ReserveRules.accepts(Money.zero), isTrue);
    expect(ReserveRules.accepts(Money.max), isTrue);
    expect(ReserveRules.accepts(const Money(-1)), isFalse);
    expect(ReserveRules.accepts(Money.max + const Money(1)), isFalse);
  });
}
