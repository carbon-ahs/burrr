import 'package:intl/intl.dart';

/// Formats dates and times for display.
abstract final class DateTimeFormatter {
  static final DateFormat _shortDateTime = DateFormat('d MMM, h:mm a');
  static final DateFormat _weekdayShort = DateFormat('E');
  static final DateFormat _shortDate = DateFormat('d MMM');

  static String shortDateTime(DateTime value) => _shortDateTime.format(value);

  /// Three-letter weekday for chart labels, for example `Mon`.
  static String weekdayShort(DateTime value) => _weekdayShort.format(value);

  /// Day and month for chart tooltips, for example `25 Dec`.
  static String shortDate(DateTime value) => _shortDate.format(value);
}
