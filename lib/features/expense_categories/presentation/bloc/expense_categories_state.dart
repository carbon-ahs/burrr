import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/expense_categories/domain/entities/expense_category.dart';
import 'package:equatable/equatable.dart';

enum ExpenseCategoriesStatus { initial, loading, success, failure }

enum ExpenseCategoriesActionStatus { idle, submitting, success, failure }

/// State of the category management screen.
class ExpenseCategoriesState extends Equatable {
  const ExpenseCategoriesState({
    this.status = ExpenseCategoriesStatus.initial,
    this.categories = const [],
    this.failure,
    this.actionStatus = ExpenseCategoriesActionStatus.idle,
    this.actionFailure,
  });

  final ExpenseCategoriesStatus status;
  final List<ExpenseCategory> categories;
  final Failure? failure;
  final ExpenseCategoriesActionStatus actionStatus;
  final Failure? actionFailure;

  bool get isActionSubmitting =>
      actionStatus == ExpenseCategoriesActionStatus.submitting;

  static const Object _unset = Object();

  ExpenseCategoriesState copyWith({
    ExpenseCategoriesStatus? status,
    List<ExpenseCategory>? categories,
    Object? failure = _unset,
    ExpenseCategoriesActionStatus? actionStatus,
    Object? actionFailure = _unset,
  }) {
    return ExpenseCategoriesState(
      status: status ?? this.status,
      categories: categories ?? this.categories,
      failure: identical(failure, _unset) ? this.failure : failure as Failure?,
      actionStatus: actionStatus ?? this.actionStatus,
      actionFailure: identical(actionFailure, _unset)
          ? this.actionFailure
          : actionFailure as Failure?,
    );
  }

  @override
  List<Object?> get props => [
    status,
    categories,
    failure,
    actionStatus,
    actionFailure,
  ];
}
