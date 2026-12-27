import 'package:burrr/features/entries/domain/entities/entry_filter.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';

/// Applies the kind and local-date filter to a list of entries.
class FilterEntries {
  const FilterEntries();

  List<MoneyEntry> call({
    required List<MoneyEntry> entries,
    required EntryFilter filter,
  }) {
    final start = filter.startDate;
    final end = filter.endDate;
    final startBound = start == null
        ? null
        : DateTime(start.year, start.month, start.day);
    final endBound = end == null
        ? null
        : DateTime(end.year, end.month, end.day + 1);

    return entries.where((entry) {
      if (filter.kind != null && entry.kind != filter.kind) {
        return false;
      }
      final occurredAt = entry.occurredAt;
      if (startBound != null && occurredAt.isBefore(startBound)) {
        return false;
      }
      if (endBound != null && !occurredAt.isBefore(endBound)) {
        return false;
      }
      return true;
    }).toList();
  }
}
