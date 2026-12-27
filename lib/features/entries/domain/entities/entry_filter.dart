import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:equatable/equatable.dart';

/// User-selected constraints for the all-entries list.
class EntryFilter extends Equatable {
  const EntryFilter({this.kind, this.startDate, this.endDate});

  /// `null` includes both income and expense entries.
  final EntryKind? kind;

  /// Inclusive local calendar date bounds. `null` leaves that bound open.
  final DateTime? startDate;
  final DateTime? endDate;

  bool get hasDateRange => startDate != null && endDate != null;

  bool get isActive => kind != null || startDate != null || endDate != null;

  EntryFilter withKind(EntryKind? kind) {
    return EntryFilter(kind: kind, startDate: startDate, endDate: endDate);
  }

  EntryFilter withDateRange({DateTime? startDate, DateTime? endDate}) {
    return EntryFilter(kind: kind, startDate: startDate, endDate: endDate);
  }

  @override
  List<Object?> get props => [kind, startDate, endDate];
}
