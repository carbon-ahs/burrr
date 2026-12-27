import 'package:bloc/bloc.dart';
import 'package:burrr/features/expense_categories/domain/entities/expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/add_expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/delete_expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/get_expense_categories.dart';
import 'package:burrr/features/expense_categories/domain/usecases/rename_expense_category.dart';
import 'package:burrr/features/expense_categories/presentation/bloc/expense_categories_event.dart';
import 'package:burrr/features/expense_categories/presentation/bloc/expense_categories_state.dart';

/// Loads and edits expense categories for the management screen.
class ExpenseCategoriesBloc
    extends Bloc<ExpenseCategoriesEvent, ExpenseCategoriesState> {
  ExpenseCategoriesBloc({
    required GetExpenseCategories getExpenseCategories,
    required AddExpenseCategory addExpenseCategory,
    required RenameExpenseCategory renameExpenseCategory,
    required DeleteExpenseCategory deleteExpenseCategory,
  }) : _getExpenseCategories = getExpenseCategories,
       _addExpenseCategory = addExpenseCategory,
       _renameExpenseCategory = renameExpenseCategory,
       _deleteExpenseCategory = deleteExpenseCategory,
       super(const ExpenseCategoriesState()) {
    on<ExpenseCategoriesStarted>(_onStarted);
    on<ExpenseCategoriesRetryRequested>(_onRetryRequested);
    on<ExpenseCategoryAdded>(_onAdded);
    on<ExpenseCategoryRenamed>(_onRenamed);
    on<ExpenseCategoryDeleted>(_onDeleted);
    on<ExpenseCategoriesActionCleared>(_onActionCleared);
  }

  final GetExpenseCategories _getExpenseCategories;
  final AddExpenseCategory _addExpenseCategory;
  final RenameExpenseCategory _renameExpenseCategory;
  final DeleteExpenseCategory _deleteExpenseCategory;

  Future<void> _onStarted(
    ExpenseCategoriesStarted event,
    Emitter<ExpenseCategoriesState> emit,
  ) {
    return _loadCategories(emit);
  }

  Future<void> _onRetryRequested(
    ExpenseCategoriesRetryRequested event,
    Emitter<ExpenseCategoriesState> emit,
  ) {
    return _loadCategories(emit);
  }

  Future<void> _loadCategories(Emitter<ExpenseCategoriesState> emit) async {
    emit(
      state.copyWith(status: ExpenseCategoriesStatus.loading, failure: null),
    );
    final result = await _getExpenseCategories();
    result.fold(
      (failure) {
        addError(failure);
        emit(
          state.copyWith(
            status: ExpenseCategoriesStatus.failure,
            failure: failure,
          ),
        );
      },
      (categories) {
        emit(
          state.copyWith(
            status: ExpenseCategoriesStatus.success,
            categories: categories,
            failure: null,
          ),
        );
      },
    );
  }

  Future<void> _onAdded(
    ExpenseCategoryAdded event,
    Emitter<ExpenseCategoriesState> emit,
  ) async {
    if (state.isActionSubmitting) {
      return;
    }
    emit(
      state.copyWith(
        actionStatus: ExpenseCategoriesActionStatus.submitting,
        actionFailure: null,
      ),
    );
    final result = await _addExpenseCategory(name: event.name);
    result.fold(
      (failure) {
        addError(failure);
        emit(
          state.copyWith(
            actionStatus: ExpenseCategoriesActionStatus.failure,
            actionFailure: failure,
          ),
        );
      },
      (category) {
        final updated = [...state.categories, category]
          ..sort((a, b) => a.id.compareTo(b.id));
        emit(
          state.copyWith(
            categories: updated,
            actionStatus: ExpenseCategoriesActionStatus.success,
            actionFailure: null,
          ),
        );
      },
    );
  }

  Future<void> _onRenamed(
    ExpenseCategoryRenamed event,
    Emitter<ExpenseCategoriesState> emit,
  ) async {
    if (state.isActionSubmitting) {
      return;
    }
    emit(
      state.copyWith(
        actionStatus: ExpenseCategoriesActionStatus.submitting,
        actionFailure: null,
      ),
    );
    final result = await _renameExpenseCategory(id: event.id, name: event.name);
    result.fold(
      (failure) {
        addError(failure);
        emit(
          state.copyWith(
            actionStatus: ExpenseCategoriesActionStatus.failure,
            actionFailure: failure,
          ),
        );
      },
      (_) {
        final trimmedName = event.name.trim();
        final updated = [
          for (final category in state.categories)
            if (category.id == event.id)
              ExpenseCategory(
                id: category.id,
                name: trimmedName,
                createdAt: category.createdAt,
                updatedAt: category.updatedAt,
                deletedAt: category.deletedAt,
              )
            else
              category,
        ];
        emit(
          state.copyWith(
            categories: updated,
            actionStatus: ExpenseCategoriesActionStatus.success,
            actionFailure: null,
          ),
        );
      },
    );
  }

  Future<void> _onDeleted(
    ExpenseCategoryDeleted event,
    Emitter<ExpenseCategoriesState> emit,
  ) async {
    if (state.isActionSubmitting) {
      return;
    }
    emit(
      state.copyWith(
        actionStatus: ExpenseCategoriesActionStatus.submitting,
        actionFailure: null,
      ),
    );
    final result = await _deleteExpenseCategory(id: event.id);
    result.fold(
      (failure) {
        addError(failure);
        emit(
          state.copyWith(
            actionStatus: ExpenseCategoriesActionStatus.failure,
            actionFailure: failure,
          ),
        );
      },
      (_) {
        emit(
          state.copyWith(
            categories: [
              for (final category in state.categories)
                if (category.id != event.id) category,
            ],
            actionStatus: ExpenseCategoriesActionStatus.success,
            actionFailure: null,
          ),
        );
      },
    );
  }

  void _onActionCleared(
    ExpenseCategoriesActionCleared event,
    Emitter<ExpenseCategoriesState> emit,
  ) {
    emit(
      state.copyWith(
        actionStatus: ExpenseCategoriesActionStatus.idle,
        actionFailure: null,
      ),
    );
  }
}
