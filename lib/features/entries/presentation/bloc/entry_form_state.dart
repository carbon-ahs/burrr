import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/expense_categories/domain/entities/expense_category.dart';
import 'package:equatable/equatable.dart';

enum EntryFormStatus { editing, submitting, deleting, success, failure }

enum EntryFormCategoryLoadStatus { loading, loaded, failure }

enum EntryFormCategoryDialogStatus { idle, submitting, success, failure }

/// What the sheet returns to its caller after closing.
enum EntryFormResult { saved, updated, deleted }

/// State of the add/edit entry form.
///
/// A single class with [copyWith] is used because the amount, time, payment
/// mode, note, and category stay visible while saving or deleting.
class EntryFormState extends Equatable {
  const EntryFormState({
    required this.occurredAt,
    this.amount = 0,
    this.kind = EntryKind.income,
    this.categoryId,
    this.paymentMode = PaymentMode.cash,
    this.note = '',
    this.status = EntryFormStatus.editing,
    this.failure,
    this.showAmountError = false,
    this.showCategoryError = false,
    this.editingEntry,
    this.categories = const [],
    this.categoryLoadStatus = EntryFormCategoryLoadStatus.loading,
    this.categoryLoadFailure,
    this.categoryDialogStatus = EntryFormCategoryDialogStatus.idle,
    this.categoryCreationFailure,
    this.result,
  });

  final int amount;
  final EntryKind kind;
  final int? categoryId;
  final DateTime occurredAt;
  final PaymentMode paymentMode;
  final String note;
  final EntryFormStatus status;
  final Failure? failure;
  final bool showAmountError;
  final bool showCategoryError;
  final MoneyEntry? editingEntry;
  final List<ExpenseCategory> categories;
  final EntryFormCategoryLoadStatus categoryLoadStatus;
  final Failure? categoryLoadFailure;
  final EntryFormCategoryDialogStatus categoryDialogStatus;
  final Failure? categoryCreationFailure;
  final EntryFormResult? result;

  bool get isEditing => editingEntry != null;

  bool get isSubmitting => status == EntryFormStatus.submitting;

  bool get isDeleting => status == EntryFormStatus.deleting;

  bool get isLocked =>
      status == EntryFormStatus.submitting ||
      status == EntryFormStatus.deleting ||
      status == EntryFormStatus.success;

  static const Object _unset = Object();

  EntryFormState copyWith({
    int? amount,
    EntryKind? kind,
    Object? categoryId = _unset,
    DateTime? occurredAt,
    PaymentMode? paymentMode,
    String? note,
    EntryFormStatus? status,
    Object? failure = _unset,
    bool? showAmountError,
    bool? showCategoryError,
    Object? editingEntry = _unset,
    List<ExpenseCategory>? categories,
    EntryFormCategoryLoadStatus? categoryLoadStatus,
    Object? categoryLoadFailure = _unset,
    EntryFormCategoryDialogStatus? categoryDialogStatus,
    Object? categoryCreationFailure = _unset,
    Object? result = _unset,
  }) {
    return EntryFormState(
      amount: amount ?? this.amount,
      kind: kind ?? this.kind,
      categoryId: identical(categoryId, _unset)
          ? this.categoryId
          : categoryId as int?,
      occurredAt: occurredAt ?? this.occurredAt,
      paymentMode: paymentMode ?? this.paymentMode,
      note: note ?? this.note,
      status: status ?? this.status,
      failure: identical(failure, _unset) ? this.failure : failure as Failure?,
      showAmountError: showAmountError ?? this.showAmountError,
      showCategoryError: showCategoryError ?? this.showCategoryError,
      editingEntry: identical(editingEntry, _unset)
          ? this.editingEntry
          : editingEntry as MoneyEntry?,
      categories: categories ?? this.categories,
      categoryLoadStatus: categoryLoadStatus ?? this.categoryLoadStatus,
      categoryLoadFailure: identical(categoryLoadFailure, _unset)
          ? this.categoryLoadFailure
          : categoryLoadFailure as Failure?,
      categoryDialogStatus: categoryDialogStatus ?? this.categoryDialogStatus,
      categoryCreationFailure: identical(categoryCreationFailure, _unset)
          ? this.categoryCreationFailure
          : categoryCreationFailure as Failure?,
      result: identical(result, _unset)
          ? this.result
          : result as EntryFormResult?,
    );
  }

  @override
  List<Object?> get props => [
    amount,
    kind,
    categoryId,
    occurredAt,
    paymentMode,
    note,
    status,
    failure,
    showAmountError,
    showCategoryError,
    editingEntry,
    categories,
    categoryLoadStatus,
    categoryLoadFailure,
    categoryDialogStatus,
    categoryCreationFailure,
    result,
  ];
}
