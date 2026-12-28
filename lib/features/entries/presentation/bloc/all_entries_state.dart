import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/domain/entities/entry_filter.dart';
import 'package:burrr/features/entries/domain/entities/entry_sort_order.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:equatable/equatable.dart';

enum AllEntriesStatus { initial, loading, success, failure }

/// State of the all-entries list and its active filters.
class AllEntriesState extends Equatable {
  const AllEntriesState({
    this.status = AllEntriesStatus.initial,
    this.entries = const [],
    this.filter = const EntryFilter(),
    this.sortOrder = EntrySortOrder.newestFirst,
    this.failure,
  });

  final AllEntriesStatus status;

  /// Visible entries after applying [filter] and [sortOrder].
  final List<MoneyEntry> entries;
  final EntryFilter filter;
  final EntrySortOrder sortOrder;
  final Failure? failure;

  static const Object _unset = Object();

  AllEntriesState copyWith({
    AllEntriesStatus? status,
    List<MoneyEntry>? entries,
    EntryFilter? filter,
    EntrySortOrder? sortOrder,
    Object? failure = _unset,
  }) {
    return AllEntriesState(
      status: status ?? this.status,
      entries: entries ?? this.entries,
      filter: filter ?? this.filter,
      sortOrder: sortOrder ?? this.sortOrder,
      failure: identical(failure, _unset) ? this.failure : failure as Failure?,
    );
  }

  @override
  List<Object?> get props => [status, entries, filter, sortOrder, failure];
}
