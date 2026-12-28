import 'package:burrr/features/entries/domain/entities/entry_sort_order.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';

/// Sorts entries by their occurred date.
class SortEntries {
  const SortEntries();

  List<MoneyEntry> call({
    required List<MoneyEntry> entries,
    required EntrySortOrder order,
  }) {
    final descending = order == EntrySortOrder.newestFirst;
    final sorted = List<MoneyEntry>.of(entries);
    sorted.sort((a, b) {
      final occurredComparison = a.occurredAt.compareTo(b.occurredAt);
      if (occurredComparison != 0) {
        return descending ? -occurredComparison : occurredComparison;
      }
      final createdComparison = a.createdAt.compareTo(b.createdAt);
      if (createdComparison != 0) {
        return descending ? -createdComparison : createdComparison;
      }
      return descending ? b.id.compareTo(a.id) : a.id.compareTo(b.id);
    });
    return sorted;
  }
}
