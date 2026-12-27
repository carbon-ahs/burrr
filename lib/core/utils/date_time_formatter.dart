import 'package:intl/intl.dart';

/// Formats dates and times for display.
abstract final class DateTimeFormatter {
  static final DateFormat _shortDateTime = DateFormat('d MMM, h:mm a');
  static final DateFormat _weekdayShort = DateFormat('E');
  static final DateFormat _shortDate = DateFormat('d MMM');
  static final DateFormat _dateWithYear = DateFormat('d MMM yyyy');

  static String shortDateTime(DateTime value) => _shortDateTime.format(value);

  /// Three-letter weekday for chart labels, for example `Mon`.
  static String weekdayShort(DateTime value) => _weekdayShort.format(value);

  /// Day and month for chart tooltips, for example `25 Dec`.
  static String shortDate(DateTime value) => _shortDate.format(value);

  /// Inclusive date range label, for example `25 Dec 2026 – 27 Dec 2026`.
  static String dateRange(DateTime start, DateTime end) {
    return '${_dateWithYear.format(start)} – ${_dateWithYear.format(end)}';
  }
}
