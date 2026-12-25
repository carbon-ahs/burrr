import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:equatable/equatable.dart';

/// A single income entry recorded by the doctor.
class IncomeEntry extends Equatable {
  const IncomeEntry({
    required this.id,
    required this.amount,
    required this.occurredAt,
    required this.paymentMode,
    required this.createdAt,
    required this.updatedAt,
    this.note,
    this.deletedAt,
  });

  /// UUID v4 identifier generated on the device.
  final String id;

  /// Whole Bangladeshi Taka. Never negative for a saved entry.
  final int amount;

  /// When the money was received.
  final DateTime occurredAt;

  final PaymentMode paymentMode;

  /// Optional free-form note.
  final String? note;

  final DateTime createdAt;

  final DateTime updatedAt;

  /// Soft delete marker. `null` while the entry is active.
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  @override
  List<Object?> get props => [
    id,
    amount,
    occurredAt,
    paymentMode,
    note,
    createdAt,
    updatedAt,
    deletedAt,
  ];
}
