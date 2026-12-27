import 'package:burrr/core/constants/app_dimensions.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/core/utils/failure_messages.dart';
import 'package:burrr/core/widgets/category_name_dialog.dart';
import 'package:burrr/features/expense_categories/domain/entities/expense_category.dart';
import 'package:burrr/features/expense_categories/presentation/bloc/expense_categories_bloc.dart';
import 'package:burrr/features/expense_categories/presentation/bloc/expense_categories_event.dart';
import 'package:burrr/features/expense_categories/presentation/bloc/expense_categories_state.dart';
import 'package:burrr/features/expense_categories/presentation/widgets/expense_category_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Consumes [ExpenseCategoriesBloc] and lists, adds, renames, and deletes
/// expense categories.
class ExpenseCategoriesView extends StatelessWidget {
  const ExpenseCategoriesView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.expenseCategoriesTitle)),
      floatingActionButton: Builder(
        builder: (context) => FloatingActionButton.extended(
          onPressed: () => _openNameDialog(context),
          tooltip: AppStrings.addCategory,
          icon: const Icon(Icons.add),
          label: const Text(AppStrings.addCategory),
        ),
      ),
      body: BlocBuilder<ExpenseCategoriesBloc, ExpenseCategoriesState>(
        builder: (context, state) {
          final bloc = context.read<ExpenseCategoriesBloc>();
          final failure = state.failure;

          if (state.status == ExpenseCategoriesStatus.initial ||
              (state.status == ExpenseCategoriesStatus.loading &&
                  state.categories.isEmpty)) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.status == ExpenseCategoriesStatus.failure &&
              state.categories.isEmpty &&
              failure != null) {
            return _ErrorView(
              message: failureMessage(failure),
              onRetry: () => bloc.add(const ExpenseCategoriesRetryRequested()),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(AppDimensions.spacingLG),
            itemCount: state.categories.length,
            separatorBuilder: (_, _) =>
                const SizedBox(height: AppDimensions.spacingSM),
            itemBuilder: (context, index) {
              final category = state.categories[index];
              return ExpenseCategoryTile(
                category: category,
                onRename: () => _openNameDialog(context, category: category),
                onDelete: () => _openDeleteDialog(context, category),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _openNameDialog(
    BuildContext context, {
    ExpenseCategory? category,
  }) async {
    final bloc = context.read<ExpenseCategoriesBloc>();
    bloc.add(const ExpenseCategoriesActionCleared());
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BlocProvider<ExpenseCategoriesBloc>.value(
        value: bloc,
        child: _CategoryNameDialogHost(category: category),
      ),
    );
    bloc.add(const ExpenseCategoriesActionCleared());
  }

  Future<void> _openDeleteDialog(
    BuildContext context,
    ExpenseCategory category,
  ) async {
    final bloc = context.read<ExpenseCategoriesBloc>();
    bloc.add(const ExpenseCategoriesActionCleared());
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BlocProvider<ExpenseCategoriesBloc>.value(
        value: bloc,
        child: _DeleteCategoryDialogHost(category: category),
      ),
    );
    bloc.add(const ExpenseCategoriesActionCleared());
  }
}

class _CategoryNameDialogHost extends StatelessWidget {
  const _CategoryNameDialogHost({this.category});

  final ExpenseCategory? category;

  @override
  Widget build(BuildContext context) {
    final category = this.category;
    return BlocConsumer<ExpenseCategoriesBloc, ExpenseCategoriesState>(
      listenWhen: (previous, current) =>
          previous.actionStatus != current.actionStatus &&
          current.actionStatus == ExpenseCategoriesActionStatus.success,
      listener: (context, state) {
        Navigator.of(context).pop();
      },
      builder: (context, state) {
        final failure = state.actionFailure;
        return CategoryNameDialog(
          title: category == null
              ? AppStrings.addCategory
              : AppStrings.renameCategory,
          confirmLabel: AppStrings.save,
          initialName: category?.name ?? '',
          busy: state.isActionSubmitting,
          errorMessage: failure == null ? null : failureMessage(failure),
          onSubmit: (name) {
            final bloc = context.read<ExpenseCategoriesBloc>();
            if (category == null) {
              bloc.add(ExpenseCategoryAdded(name: name));
            } else {
              bloc.add(ExpenseCategoryRenamed(id: category.id, name: name));
            }
          },
          onCancel: () {
            context.read<ExpenseCategoriesBloc>().add(
              const ExpenseCategoriesActionCleared(),
            );
            Navigator.of(context).pop();
          },
        );
      },
    );
  }
}

class _DeleteCategoryDialogHost extends StatelessWidget {
  const _DeleteCategoryDialogHost({required this.category});

  final ExpenseCategory category;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ExpenseCategoriesBloc, ExpenseCategoriesState>(
      listenWhen: (previous, current) =>
          previous.actionStatus != current.actionStatus &&
          current.actionStatus == ExpenseCategoriesActionStatus.success,
      listener: (context, state) {
        Navigator.of(context).pop();
      },
      builder: (context, state) {
        final theme = Theme.of(context);
        final failure = state.actionFailure;
        final submitting = state.isActionSubmitting;
        return AlertDialog(
          title: const Text(AppStrings.deleteCategoryConfirmTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(AppStrings.deleteCategoryConfirmMessage),
              if (failure != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    failureMessage(failure),
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: submitting
                  ? null
                  : () {
                      context.read<ExpenseCategoriesBloc>().add(
                        const ExpenseCategoriesActionCleared(),
                      );
                      Navigator.of(context).pop();
                    },
              child: const Text(AppStrings.cancel),
            ),
            FilledButton(
              onPressed: submitting
                  ? null
                  : () {
                      context.read<ExpenseCategoriesBloc>().add(
                        ExpenseCategoryDeleted(id: category.id),
                      );
                    },
              child: submitting
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text(AppStrings.delete),
            ),
          ],
        );
      },
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spacingLG),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: AppDimensions.spacingMD),
            FilledButton(
              onPressed: onRetry,
              child: const Text(AppStrings.retry),
            ),
          ],
        ),
      ),
    );
  }
}
