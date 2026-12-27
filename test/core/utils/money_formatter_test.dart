import 'package:burrr/core/utils/money_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(MoneyFormatter, () {
    test('formats whole Taka with the currency symbol and grouping', () {
      expect(MoneyFormatter.format(0), '৳0');
      expect(MoneyFormatter.format(1000), '৳1,000');
      expect(MoneyFormatter.format(125000), '৳125,000');
    });

    test('formats income with an explicit plus sign', () {
      expect(MoneyFormatter.formatIncome(1000), '+৳1,000');
      expect(MoneyFormatter.formatIncome(0), '+৳0');
      expect(MoneyFormatter.formatIncome(-500), '+৳500');
    });

    test('formats expenses with a minus sign', () {
      expect(MoneyFormatter.formatExpense(500), '-৳500');
      expect(MoneyFormatter.formatExpense(0), '-৳0');
      expect(MoneyFormatter.formatExpense(-500), '-৳500');
    });

    test('formats net totals with positive, negative, and zero signs', () {
      expect(MoneyFormatter.formatNet(1500), '+৳1,500');
      expect(MoneyFormatter.formatNet(-500), '-৳500');
      expect(MoneyFormatter.formatNet(0), '৳0');
    });

    test('compact format abbreviates large axis amounts', () {
      expect(MoneyFormatter.compactNumberFormat.format(1000), contains('1K'));
    });
  });
}
