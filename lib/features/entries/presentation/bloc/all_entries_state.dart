import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:equatable/equatable.dart';

enum AllEntriesStatus { initial, loading, success, failure }

/// State of the all-entries list.
class AllEntriesState extends Equatable {
  const AllEntriesState({
    this.status = AllEntriesStatus.initial,
    this.entries = const [],
    this.failure,
  });

  final AllEntriesStatus status;
  final List<MoneyEntry> entries;
  final Failure? failure;

  static const Object _unset = Object();

  AllEntriesState copyWith({
    AllEntriesStatus? status,
    List<MoneyEntry>? entries,
    Object? failure = _unset,
  }) {
    return AllEntriesState(
      status: status ?? this.status,
      entries: entries ?? this.entries,
      failure: identical(failure, _unset) ? this.failure : failure as Failure?,
    );
  }

  @override
  List<Object?> get props => [status, entries, failure];
}
