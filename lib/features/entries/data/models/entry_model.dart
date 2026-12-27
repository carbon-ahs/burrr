import 'package:burrr/core/database/database_tables.dart';
import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';

/// Maps a [MoneyEntry] to and from its `entries` table row.
class EntryModel {
  const EntryModel({
    required this.id,
    required this.amount,
    required this.kind,
    required this.occurredAt,
    required this.paymentMode,
    required this.createdAt,
    required this.updatedAt,
    this.categoryId,
    this.categoryName,
    this.note,
    this.deletedAt,
  });

  factory EntryModel.fromEntity(MoneyEntry entry) {
    return EntryModel(
      id: entry.id,
      amount: entry.amount,
      kind: entry.kind,
      categoryId: entry.categoryId,
      categoryName: entry.categoryName,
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
      kind: _entryKindFromName(map[EntryColumns.kind]! as String),
      categoryId: map[EntryColumns.categoryId] as int?,
      categoryName: map[EntryQueryAliases.categoryName] as String?,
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
  final EntryKind kind;
  final int? categoryId;
  final String? categoryName;
  final DateTime occurredAt;
  final PaymentMode paymentMode;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  /// Row values persisted to `entries`. [categoryName] is read-only.
  Map<String, Object?> toDatabaseMap() {
    return {
      EntryColumns.id: id,
      EntryColumns.amount: amount,
      EntryColumns.kind: kind.name,
      EntryColumns.categoryId: categoryId,
      EntryColumns.occurredAt: occurredAt.millisecondsSinceEpoch,
      EntryColumns.paymentMode: paymentMode.name,
      EntryColumns.note: note,
      EntryColumns.createdAt: createdAt.millisecondsSinceEpoch,
      EntryColumns.updatedAt: updatedAt.millisecondsSinceEpoch,
      EntryColumns.deletedAt: deletedAt?.millisecondsSinceEpoch,
    };
  }

  MoneyEntry toEntity() {
    return MoneyEntry(
      id: id,
      amount: amount,
      kind: kind,
      categoryId: categoryId,
      categoryName: categoryName,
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

  static EntryKind _entryKindFromName(String name) {
    return EntryKind.values.firstWhere(
      (kind) => kind.name == name,
      orElse: () => EntryKind.income,
    );
  }

  static PaymentMode _paymentModeFromName(String name) {
    return PaymentMode.values.firstWhere(
      (mode) => mode.name == name,
      orElse: () => PaymentMode.cash,
    );
  }
}
