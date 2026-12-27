import 'package:burrr/core/utils/date_time_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(DateTimeFormatter, () {
    test('formats an inclusive date range with years', () {
      expect(
        DateTimeFormatter.dateRange(
          DateTime(2026, 12, 25),
          DateTime(2026, 12, 27),
        ),
        '25 Dec 2026 – 27 Dec 2026',
      );
    });
  });
}
