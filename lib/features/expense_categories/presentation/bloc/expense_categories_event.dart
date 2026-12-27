import 'package:equatable/equatable.dart';

sealed class ExpenseCategoriesEvent extends Equatable {
  const ExpenseCategoriesEvent();

  @override
  List<Object> get props => [];
}

final class ExpenseCategoriesStarted extends ExpenseCategoriesEvent {
  const ExpenseCategoriesStarted();
}

final class ExpenseCategoriesRetryRequested extends ExpenseCategoriesEvent {
  const ExpenseCategoriesRetryRequested();
}

final class ExpenseCategoryAdded extends ExpenseCategoriesEvent {
  const ExpenseCategoryAdded({required this.name});

  final String name;

  @override
  List<Object> get props => [name];
}

final class ExpenseCategoryRenamed extends ExpenseCategoriesEvent {
  const ExpenseCategoryRenamed({required this.id, required this.name});

  final int id;
  final String name;

  @override
  List<Object> get props => [id, name];
}

final class ExpenseCategoryDeleted extends ExpenseCategoriesEvent {
  const ExpenseCategoryDeleted({required this.id});

  final int id;

  @override
  List<Object> get props => [id];
}

final class ExpenseCategoriesActionCleared extends ExpenseCategoriesEvent {
  const ExpenseCategoriesActionCleared();
}
