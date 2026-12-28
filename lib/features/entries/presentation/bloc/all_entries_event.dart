import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:equatable/equatable.dart';

sealed class AllEntriesEvent extends Equatable {
  const AllEntriesEvent();

  @override
  List<Object?> get props => [];
}

final class AllEntriesDataRequested extends AllEntriesEvent {
  const AllEntriesDataRequested();
}

final class AllEntriesKindFilterChanged extends AllEntriesEvent {
  const AllEntriesKindFilterChanged(this.kind);

  final EntryKind? kind;

  @override
  List<Object?> get props => [kind];
}

final class AllEntriesDateRangeFilterChanged extends AllEntriesEvent {
  const AllEntriesDateRangeFilterChanged({this.startDate, this.endDate});

  final DateTime? startDate;
  final DateTime? endDate;

  @override
  List<Object?> get props => [startDate, endDate];
}

final class AllEntriesSearchQueryChanged extends AllEntriesEvent {
  const AllEntriesSearchQueryChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

final class AllEntriesFiltersReset extends AllEntriesEvent {
  const AllEntriesFiltersReset();
}

final class AllEntriesSortOrderToggled extends AllEntriesEvent {
  const AllEntriesSortOrderToggled();
}
