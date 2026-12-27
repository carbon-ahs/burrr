import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/settings/domain/entities/default_entry_kind.dart';
import 'package:equatable/equatable.dart';

enum DefaultEntryKindStatus { initial, ready, failure }

/// State of the default entry kind preference.
class DefaultEntryKindState extends Equatable {
  const DefaultEntryKindState({
    this.status = DefaultEntryKindStatus.initial,
    this.kind = DefaultEntryKind.expense,
    this.failure,
  });

  final DefaultEntryKindStatus status;
  final DefaultEntryKind kind;
  final Failure? failure;

  static const Object _unset = Object();

  DefaultEntryKindState copyWith({
    DefaultEntryKindStatus? status,
    DefaultEntryKind? kind,
    Object? failure = _unset,
  }) {
    return DefaultEntryKindState(
      status: status ?? this.status,
      kind: kind ?? this.kind,
      failure: identical(failure, _unset) ? this.failure : failure as Failure?,
    );
  }

  @override
  List<Object?> get props => [status, kind, failure];
}
