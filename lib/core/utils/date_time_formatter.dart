import 'package:intl/intl.dart';

/// Formats dates and times for display.
abstract final class DateTimeFormatter {
  static final DateFormat _shortDateTime = DateFormat('d MMM, h:mm a');

  static String shortDateTime(DateTime value) => _shortDateTime.format(value);
}
