import 'package:burrr/core/di/injection.dart';
import 'package:burrr/features/expense_categories/domain/usecases/add_expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/delete_expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/get_expense_categories.dart';
import 'package:burrr/features/expense_categories/domain/usecases/rename_expense_category.dart';
import 'package:burrr/features/expense_categories/presentation/bloc/expense_categories_bloc.dart';
import 'package:burrr/features/expense_categories/presentation/bloc/expense_categories_event.dart';
import 'package:burrr/features/expense_categories/presentation/views/expense_categories_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Provides [ExpenseCategoriesBloc] to [ExpenseCategoriesView].
class ExpenseCategoriesPage extends StatelessWidget {
  const ExpenseCategoriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ExpenseCategoriesBloc>(
      create: (_) => ExpenseCategoriesBloc(
        getExpenseCategories: getIt<GetExpenseCategories>(),
        addExpenseCategory: getIt<AddExpenseCategory>(),
        renameExpenseCategory: getIt<RenameExpenseCategory>(),
        deleteExpenseCategory: getIt<DeleteExpenseCategory>(),
      )..add(const ExpenseCategoriesStarted()),
      child: const ExpenseCategoriesView(),
    );
  }
}
