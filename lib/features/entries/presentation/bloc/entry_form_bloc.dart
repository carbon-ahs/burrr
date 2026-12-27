import 'package:bloc/bloc.dart';
import 'package:burrr/core/constants/input_limits.dart';
import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/domain/usecases/add_entry.dart';
import 'package:burrr/features/entries/domain/usecases/delete_entry.dart';
import 'package:burrr/features/entries/domain/usecases/update_entry.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_event.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_state.dart';
import 'package:burrr/features/expense_categories/domain/entities/expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/add_expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/get_expense_categories.dart';

/// Drives the add/edit entry bottom sheet.
class EntryFormBloc extends Bloc<EntryFormEvent, EntryFormState> {
  EntryFormBloc({
    required AddEntry addEntry,
    required UpdateEntry updateEntry,
    required DeleteEntry deleteEntry,
    required GetExpenseCategories getExpenseCategories,
    required AddExpenseCategory addExpenseCategory,
    required EntryKind defaultKind,
    DateTime Function()? clock,
  }) : _addEntry = addEntry,
       _updateEntry = updateEntry,
       _deleteEntry = deleteEntry,
       _getExpenseCategories = getExpenseCategories,
       _addExpenseCategory = addExpenseCategory,
       super(
         EntryFormState(
           occurredAt: (clock ?? DateTime.now)(),
           kind: defaultKind,
           categoryId: defaultKind == EntryKind.expense
               ? ExpenseCategory.othersId
               : null,
         ),
       ) {
    on<EntryFormStarted>(_onStarted);
    on<EntryFormDigitPressed>(_onDigitPressed);
    on<EntryFormDoubleZeroPressed>(_onDoubleZeroPressed);
    on<EntryFormBackspacePressed>(_onBackspacePressed);
    on<EntryFormClearPressed>(_onClearPressed);
    on<EntryFormQuickAmountAdded>(_onQuickAmountAdded);
    on<EntryFormOccurredAtChanged>(_onOccurredAtChanged);
    on<EntryFormPaymentModeChanged>(_onPaymentModeChanged);
    on<EntryFormNoteChanged>(_onNoteChanged);
    on<EntryFormKindChanged>(_onKindChanged);
    on<EntryFormCategoryChanged>(_onCategoryChanged);
    on<EntryFormCategoryDialogOpened>(_onCategoryDialogOpened);
    on<EntryFormCategoryCreated>(_onCategoryCreated);
    on<EntryFormCategoriesRetryRequested>(_onCategoriesRetryRequested);
    on<EntryFormSubmitted>(_onSubmitted);
    on<EntryFormDeleteRequested>(_onDeleteRequested);
  }

  final AddEntry _addEntry;
  final UpdateEntry _updateEntry;
  final DeleteEntry _deleteEntry;
  final GetExpenseCategories _getExpenseCategories;
  final AddExpenseCategory _addExpenseCategory;

  bool _hasStarted = false;

  static const Object _keep = Object();

  bool _canEdit(EntryFormState state) {
    return state.status != EntryFormStatus.submitting &&
        state.status != EntryFormStatus.deleting &&
        state.status != EntryFormStatus.success;
  }

  EntryFormState _editedState(
    EntryFormState state, {
    int? amount,
    EntryKind? kind,
    Object? categoryId = _keep,
    DateTime? occurredAt,
    PaymentMode? paymentMode,
    String? note,
    bool clearCategoryError = false,
  }) {
    return state.copyWith(
      amount: amount,
      kind: kind,
      categoryId: categoryId,
      occurredAt: occurredAt,
      paymentMode: paymentMode,
      note: note,
      status: EntryFormStatus.editing,
      failure: null,
      showAmountError: false,
      showCategoryError: clearCategoryError ? false : null,
    );
  }

  bool _isValidCategory(int? id, List<ExpenseCategory> categories) {
    if (id == null) {
      return false;
    }
    if (id == ExpenseCategory.othersId) {
      return true;
    }
    return categories.any((category) => category.id == id);
  }

  int _capAmount(int value) {
    return value > InputLimits.maxAmount ? InputLimits.maxAmount : value;
  }

  Future<void> _onStarted(
    EntryFormStarted event,
    Emitter<EntryFormState> emit,
  ) async {
    if (_hasStarted) {
      return;
    }
    _hasStarted = true;

    final entry = event.entry;
    if (entry != null) {
      emit(
        state.copyWith(
          editingEntry: entry,
          amount: entry.amount,
          kind: entry.kind,
          categoryId: entry.categoryId,
          occurredAt: entry.occurredAt,
          paymentMode: entry.paymentMode,
          note: entry.note ?? '',
          status: EntryFormStatus.editing,
          failure: null,
          showAmountError: false,
          showCategoryError: false,
          categoryLoadStatus: EntryFormCategoryLoadStatus.loading,
          categoryLoadFailure: null,
        ),
      );
    }

    final result = await _getExpenseCategories();
    result.fold(
      (failure) {
        addError(failure);
        emit(
          state.copyWith(
            categoryLoadStatus: EntryFormCategoryLoadStatus.failure,
            categoryLoadFailure: failure,
          ),
        );
      },
      (categories) {
        emit(
          state.copyWith(
            categories: categories,
            categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
            categoryLoadFailure: null,
          ),
        );
      },
    );
  }

  void _onDigitPressed(
    EntryFormDigitPressed event,
    Emitter<EntryFormState> emit,
  ) {
    if (!_canEdit(state)) {
      return;
    }
    emit(
      _editedState(state, amount: _capAmount(state.amount * 10 + event.digit)),
    );
  }

  void _onDoubleZeroPressed(
    EntryFormDoubleZeroPressed event,
    Emitter<EntryFormState> emit,
  ) {
    if (!_canEdit(state)) {
      return;
    }
    emit(_editedState(state, amount: _capAmount(state.amount * 100)));
  }

  void _onBackspacePressed(
    EntryFormBackspacePressed event,
    Emitter<EntryFormState> emit,
  ) {
    if (!_canEdit(state)) {
      return;
    }
    emit(_editedState(state, amount: state.amount ~/ 10));
  }

  void _onClearPressed(
    EntryFormClearPressed event,
    Emitter<EntryFormState> emit,
  ) {
    if (!_canEdit(state)) {
      return;
    }
    emit(_editedState(state, amount: 0));
  }

  void _onQuickAmountAdded(
    EntryFormQuickAmountAdded event,
    Emitter<EntryFormState> emit,
  ) {
    if (!_canEdit(state)) {
      return;
    }
    emit(_editedState(state, amount: _capAmount(state.amount + event.amount)));
  }

  void _onOccurredAtChanged(
    EntryFormOccurredAtChanged event,
    Emitter<EntryFormState> emit,
  ) {
    if (!_canEdit(state)) {
      return;
    }
    emit(_editedState(state, occurredAt: event.occurredAt));
  }

  void _onPaymentModeChanged(
    EntryFormPaymentModeChanged event,
    Emitter<EntryFormState> emit,
  ) {
    if (!_canEdit(state)) {
      return;
    }
    emit(_editedState(state, paymentMode: event.paymentMode));
  }

  void _onNoteChanged(
    EntryFormNoteChanged event,
    Emitter<EntryFormState> emit,
  ) {
    if (!_canEdit(state)) {
      return;
    }
    emit(_editedState(state, note: event.note));
  }

  void _onKindChanged(
    EntryFormKindChanged event,
    Emitter<EntryFormState> emit,
  ) {
    if (!_canEdit(state)) {
      return;
    }
    if (event.kind == EntryKind.income) {
      emit(
        _editedState(
          state,
          kind: EntryKind.income,
          categoryId: null,
          clearCategoryError: true,
        ),
      );
      return;
    }
    final selectedCategory =
        _isValidCategory(state.categoryId, state.categories)
        ? state.categoryId
        : ExpenseCategory.othersId;
    emit(
      _editedState(
        state,
        kind: EntryKind.expense,
        categoryId: selectedCategory,
        clearCategoryError: true,
      ),
    );
  }

  void _onCategoryChanged(
    EntryFormCategoryChanged event,
    Emitter<EntryFormState> emit,
  ) {
    if (!_canEdit(state) || state.kind != EntryKind.expense) {
      return;
    }
    if (!_isValidCategory(event.categoryId, state.categories)) {
      return;
    }
    emit(
      _editedState(
        state,
        categoryId: event.categoryId,
        clearCategoryError: true,
      ),
    );
  }

  void _onCategoryDialogOpened(
    EntryFormCategoryDialogOpened event,
    Emitter<EntryFormState> emit,
  ) {
    if (!_canEdit(state)) {
      return;
    }
    emit(
      state.copyWith(
        categoryDialogStatus: EntryFormCategoryDialogStatus.idle,
        categoryCreationFailure: null,
      ),
    );
  }

  Future<void> _onCategoryCreated(
    EntryFormCategoryCreated event,
    Emitter<EntryFormState> emit,
  ) async {
    if (!_canEdit(state) ||
        state.categoryDialogStatus ==
            EntryFormCategoryDialogStatus.submitting) {
      return;
    }
    emit(
      state.copyWith(
        status: EntryFormStatus.editing,
        failure: null,
        categoryDialogStatus: EntryFormCategoryDialogStatus.submitting,
        categoryCreationFailure: null,
      ),
    );

    final result = await _addExpenseCategory(name: event.name);
    result.fold(
      (failure) {
        addError(failure);
        emit(
          state.copyWith(
            categoryDialogStatus: EntryFormCategoryDialogStatus.failure,
            categoryCreationFailure: failure,
          ),
        );
      },
      (category) {
        final categories = [...state.categories, category]
          ..sort((a, b) => a.id.compareTo(b.id));
        emit(
          state.copyWith(
            categories: categories,
            categoryId: state.kind == EntryKind.expense
                ? category.id
                : state.categoryId,
            showCategoryError: false,
            categoryDialogStatus: EntryFormCategoryDialogStatus.success,
            categoryCreationFailure: null,
          ),
        );
      },
    );
  }

  Future<void> _onCategoriesRetryRequested(
    EntryFormCategoriesRetryRequested event,
    Emitter<EntryFormState> emit,
  ) async {
    if (!_canEdit(state)) {
      return;
    }
    emit(
      state.copyWith(
        categoryLoadStatus: EntryFormCategoryLoadStatus.loading,
        categoryLoadFailure: null,
      ),
    );

    final result = await _getExpenseCategories();
    result.fold(
      (failure) {
        addError(failure);
        emit(
          state.copyWith(
            categoryLoadStatus: EntryFormCategoryLoadStatus.failure,
            categoryLoadFailure: failure,
          ),
        );
      },
      (categories) {
        emit(
          state.copyWith(
            categories: categories,
            categoryLoadStatus: EntryFormCategoryLoadStatus.loaded,
            categoryLoadFailure: null,
          ),
        );
      },
    );
  }

  Future<void> _onSubmitted(
    EntryFormSubmitted event,
    Emitter<EntryFormState> emit,
  ) async {
    if (!_canEdit(state)) {
      return;
    }

    if (state.amount <= 0) {
      emit(
        state.copyWith(
          status: EntryFormStatus.editing,
          failure: null,
          showAmountError: true,
          showCategoryError: false,
        ),
      );
      return;
    }

    if (state.kind == EntryKind.expense && state.categoryId == null) {
      emit(
        state.copyWith(
          status: EntryFormStatus.editing,
          failure: null,
          showAmountError: false,
          showCategoryError: true,
        ),
      );
      return;
    }

    final submitting = state.copyWith(
      status: EntryFormStatus.submitting,
      failure: null,
      showAmountError: false,
      showCategoryError: false,
    );
    emit(submitting);

    final editingEntry = submitting.editingEntry;
    if (editingEntry != null) {
      final result = await _updateEntry(
        original: editingEntry,
        amount: submitting.amount,
        occurredAt: submitting.occurredAt,
        kind: submitting.kind,
        categoryId: submitting.kind == EntryKind.expense
            ? submitting.categoryId
            : null,
        paymentMode: submitting.paymentMode,
        note: submitting.note,
      );
      result.fold(
        (failure) {
          addError(failure);
          emit(
            submitting.copyWith(
              status: EntryFormStatus.failure,
              failure: failure,
            ),
          );
        },
        (_) => emit(
          submitting.copyWith(
            status: EntryFormStatus.success,
            result: EntryFormResult.updated,
          ),
        ),
      );
      return;
    }

    final result = await _addEntry(
      amount: submitting.amount,
      occurredAt: submitting.occurredAt,
      paymentMode: submitting.paymentMode,
      kind: submitting.kind,
      categoryId: submitting.kind == EntryKind.expense
          ? submitting.categoryId
          : null,
      note: submitting.note,
    );
    result.fold(
      (failure) {
        addError(failure);
        emit(
          submitting.copyWith(
            status: EntryFormStatus.failure,
            failure: failure,
          ),
        );
      },
      (_) => emit(
        submitting.copyWith(
          status: EntryFormStatus.success,
          result: EntryFormResult.saved,
        ),
      ),
    );
  }

  Future<void> _onDeleteRequested(
    EntryFormDeleteRequested event,
    Emitter<EntryFormState> emit,
  ) async {
    final editingEntry = state.editingEntry;
    if (editingEntry == null || !_canEdit(state)) {
      return;
    }

    final deleting = state.copyWith(
      status: EntryFormStatus.deleting,
      failure: null,
      showAmountError: false,
      showCategoryError: false,
    );
    emit(deleting);

    final result = await _deleteEntry(id: editingEntry.id);
    result.fold(
      (failure) {
        addError(failure);
        emit(
          deleting.copyWith(status: EntryFormStatus.failure, failure: failure),
        );
      },
      (_) => emit(
        deleting.copyWith(
          status: EntryFormStatus.success,
          result: EntryFormResult.deleted,
        ),
      ),
    );
  }
}
