import 'package:burrr/core/database/database_tables.dart';
import 'package:burrr/features/entries/data/models/entry_model.dart';
import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(EntryModel, () {
    final occurredAt = DateTime(2026, 12, 25, 9, 30);
    final createdAt = DateTime(2026, 12, 25, 10);
    final updatedAt = DateTime(2026, 12, 25, 10, 5);
    final entry = MoneyEntry(
      id: 'entry-1',
      amount: 1000,
      occurredAt: occurredAt,
      paymentMode: PaymentMode.mobileBanking,
      note: 'consultation',
      createdAt: createdAt,
      updatedAt: updatedAt,
    );

    test('maps an income entity to a database row and back', () {
      final map = EntryModel.fromEntity(entry).toDatabaseMap();

      expect(map[EntryColumns.id], 'entry-1');
      expect(map[EntryColumns.amount], 1000);
      expect(map[EntryColumns.kind], 'income');
      expect(map[EntryColumns.categoryId], isNull);
      expect(map.containsKey(EntryQueryAliases.categoryName), isFalse);
      expect(map[EntryColumns.occurredAt], occurredAt.millisecondsSinceEpoch);
      expect(map[EntryColumns.paymentMode], 'mobileBanking');
      expect(map[EntryColumns.note], 'consultation');
      expect(map[EntryColumns.createdAt], createdAt.millisecondsSinceEpoch);
      expect(map[EntryColumns.updatedAt], updatedAt.millisecondsSinceEpoch);
      expect(map[EntryColumns.deletedAt], isNull);

      final roundTripped = EntryModel.fromDatabaseMap(map).toEntity();
      expect(roundTripped, entry);
    });

    test('maps an expense with category id and joined category name', () {
      final expense = MoneyEntry(
        id: 'expense-1',
        amount: 500,
        kind: EntryKind.expense,
        categoryId: 2,
        categoryName: 'Groceries',
        occurredAt: occurredAt,
        paymentMode: PaymentMode.cash,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

      final map = EntryModel.fromEntity(expense).toDatabaseMap()
        ..[EntryQueryAliases.categoryName] = 'Groceries';

      expect(map[EntryColumns.kind], 'expense');
      expect(map[EntryColumns.categoryId], 2);
      expect(EntryModel.fromDatabaseMap(map).toEntity(), expense);
    });

    test('preserves the deletedAt marker', () {
      final deletedAt = DateTime(2026, 12, 25, 11);
      final deletedEntry = MoneyEntry(
        id: 'entry-2',
        amount: 200,
        occurredAt: occurredAt,
        paymentMode: PaymentMode.cash,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: deletedAt,
      );

      final map = EntryModel.fromEntity(deletedEntry).toDatabaseMap();
      expect(map[EntryColumns.deletedAt], deletedAt.millisecondsSinceEpoch);

      final roundTripped = EntryModel.fromDatabaseMap(map).toEntity();
      expect(roundTripped, deletedEntry);
    });

    test('falls back to cash for an unknown payment mode', () {
      final map = EntryModel.fromEntity(entry).toDatabaseMap()
        ..[EntryColumns.paymentMode] = 'unknown-mode';

      final roundTripped = EntryModel.fromDatabaseMap(map).toEntity();

      expect(roundTripped.paymentMode, PaymentMode.cash);
    });

    test('falls back to income for an unknown kind', () {
      final map = EntryModel.fromEntity(entry).toDatabaseMap()
        ..[EntryColumns.kind] = 'unknown-kind';

      final roundTripped = EntryModel.fromDatabaseMap(map).toEntity();

      expect(roundTripped.kind, EntryKind.income);
    });
  });
}
