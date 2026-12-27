import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:equatable/equatable.dart';

/// A single income or expense entry recorded by the doctor.
class MoneyEntry extends Equatable {
  const MoneyEntry({
    required this.id,
    required this.amount,
    this.kind = EntryKind.income,
    required this.occurredAt,
    required this.paymentMode,
    required this.createdAt,
    required this.updatedAt,
    this.categoryId,
    this.categoryName,
    this.note,
    this.deletedAt,
  });

  /// UUID v4 identifier generated on the device.
  final String id;

  /// Whole Bangladeshi Taka. Always positive; [kind] decides the sign.
  final int amount;

  /// Income or expense.
  final EntryKind kind;

  /// Expense category id. `null` for income, required for expenses.
  final int? categoryId;

  /// Category name filled by list queries; never persisted on the entry row.
  final String? categoryName;

  /// When the money moved.
  final DateTime occurredAt;

  final PaymentMode paymentMode;

  /// Optional free-form note.
  final String? note;

  final DateTime createdAt;

  final DateTime updatedAt;

  /// Soft delete marker. `null` while the entry is active.
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  bool get isIncome => kind == EntryKind.income;

  bool get isExpense => kind == EntryKind.expense;

  @override
  List<Object?> get props => [
    id,
    amount,
    kind,
    categoryId,
    categoryName,
    occurredAt,
    paymentMode,
    note,
    createdAt,
    updatedAt,
    deletedAt,
  ];
}
