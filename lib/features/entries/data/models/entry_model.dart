import 'package:burrr/core/database/database_tables.dart';
import 'package:burrr/features/entries/domain/entities/income_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';

/// Maps an [IncomeEntry] to and from its `entries` table row.
class EntryModel {
  const EntryModel({
    required this.id,
    required this.amount,
    required this.occurredAt,
    required this.paymentMode,
    required this.createdAt,
    required this.updatedAt,
    this.note,
    this.deletedAt,
  });

  factory EntryModel.fromEntity(IncomeEntry entry) {
    return EntryModel(
      id: entry.id,
      amount: entry.amount,
      occurredAt: entry.occurredAt,
      paymentMode: entry.paymentMode,
      note: entry.note,
      createdAt: entry.createdAt,
      updatedAt: entry.updatedAt,
      deletedAt: entry.deletedAt,
    );
  }

  factory EntryModel.fromDatabaseMap(Map<String, Object?> map) {
    return EntryModel(
      id: map[EntryColumns.id]! as String,
      amount: map[EntryColumns.amount]! as int,
      occurredAt: _dateTimeFromMilliseconds(map[EntryColumns.occurredAt]),
      paymentMode: _paymentModeFromName(
        map[EntryColumns.paymentMode]! as String,
      ),
      note: map[EntryColumns.note] as String?,
      createdAt: _dateTimeFromMilliseconds(map[EntryColumns.createdAt]),
      updatedAt: _dateTimeFromMilliseconds(map[EntryColumns.updatedAt]),
      deletedAt: map[EntryColumns.deletedAt] == null
          ? null
          : _dateTimeFromMilliseconds(map[EntryColumns.deletedAt]),
    );
  }

  final String id;
  final int amount;
  final DateTime occurredAt;
  final PaymentMode paymentMode;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  Map<String, Object?> toDatabaseMap() {
    return {
      EntryColumns.id: id,
      EntryColumns.amount: amount,
      EntryColumns.occurredAt: occurredAt.millisecondsSinceEpoch,
      EntryColumns.paymentMode: paymentMode.name,
      EntryColumns.note: note,
      EntryColumns.createdAt: createdAt.millisecondsSinceEpoch,
      EntryColumns.updatedAt: updatedAt.millisecondsSinceEpoch,
      EntryColumns.deletedAt: deletedAt?.millisecondsSinceEpoch,
    };
  }

  IncomeEntry toEntity() {
    return IncomeEntry(
      id: id,
      amount: amount,
      occurredAt: occurredAt,
      paymentMode: paymentMode,
      note: note,
      createdAt: createdAt,
      updatedAt: updatedAt,
      deletedAt: deletedAt,
    );
  }

  static DateTime _dateTimeFromMilliseconds(Object? value) {
    return DateTime.fromMillisecondsSinceEpoch(value! as int);
  }

  static PaymentMode _paymentModeFromName(String name) {
    return PaymentMode.values.firstWhere(
      (mode) => mode.name == name,
      orElse: () => PaymentMode.cash,
    );
  }
}
