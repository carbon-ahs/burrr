import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:equatable/equatable.dart';

/// User-selected constraints for the all-entries list.
class EntryFilter extends Equatable {
  const EntryFilter({
    this.kind,
    this.startDate,
    this.endDate,
    this.searchQuery = '',
  });

  /// `null` includes both income and expense entries.
  final EntryKind? kind;

  /// Inclusive local calendar date bounds. `null` leaves that bound open.
  final DateTime? startDate;
  final DateTime? endDate;

  /// Amount digits typed in the search bar. Empty means no amount search.
  final String searchQuery;

  bool get hasDateRange => startDate != null && endDate != null;

  bool get isActive =>
      kind != null ||
      startDate != null ||
      endDate != null ||
      searchQuery.trim().isNotEmpty;

  EntryFilter withKind(EntryKind? kind) {
    return EntryFilter(
      kind: kind,
      startDate: startDate,
      endDate: endDate,
      searchQuery: searchQuery,
    );
  }

  EntryFilter withDateRange({DateTime? startDate, DateTime? endDate}) {
    return EntryFilter(
      kind: kind,
      startDate: startDate,
      endDate: endDate,
      searchQuery: searchQuery,
    );
  }

  EntryFilter withSearchQuery(String searchQuery) {
    return EntryFilter(
      kind: kind,
      startDate: startDate,
      endDate: endDate,
      searchQuery: searchQuery.trim(),
    );
  }

  /// Clears kind and date constraints while keeping the amount search.
  EntryFilter resetFilters() {
    return EntryFilter(searchQuery: searchQuery);
  }

  @override
  List<Object?> get props => [kind, startDate, endDate, searchQuery];
}
