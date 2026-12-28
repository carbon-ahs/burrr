import 'package:burrr/features/entries/domain/entities/entry_sort_order.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/domain/usecases/sort_entries.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(SortEntries, () {
    const sortEntries = SortEntries();

    MoneyEntry entry({
      required String id,
      required DateTime occurredAt,
      DateTime? createdAt,
    }) {
      return MoneyEntry(
        id: id,
        amount: 1000,
        occurredAt: occurredAt,
        paymentMode: PaymentMode.cash,
        createdAt: createdAt ?? occurredAt,
        updatedAt: occurredAt,
      );
    }

    test('orders entries newest first without mutating the input list', () {
      final oldest = entry(id: 'oldest', occurredAt: DateTime(2026, 12, 20));
      final middle = entry(id: 'middle', occurredAt: DateTime(2026, 12, 24));
      final newest = entry(id: 'newest', occurredAt: DateTime(2026, 12, 25));
      final input = [middle, oldest, newest];

      final result = sortEntries(
        entries: input,
        order: EntrySortOrder.newestFirst,
      );

      expect(result, [newest, middle, oldest]);
      expect(input, [middle, oldest, newest]);
    });

    test('orders entries oldest first', () {
      final oldest = entry(id: 'oldest', occurredAt: DateTime(2026, 12, 20));
      final middle = entry(id: 'middle', occurredAt: DateTime(2026, 12, 24));
      final newest = entry(id: 'newest', occurredAt: DateTime(2026, 12, 25));

      final result = sortEntries(
        entries: [middle, newest, oldest],
        order: EntrySortOrder.oldestFirst,
      );

      expect(result, [oldest, middle, newest]);
    });

    test('breaks same-day ties by created time and then id', () {
      final first = entry(
        id: 'first',
        occurredAt: DateTime(2026, 12, 25, 9),
        createdAt: DateTime(2026, 12, 25, 9),
      );
      final second = entry(
        id: 'second',
        occurredAt: DateTime(2026, 12, 25, 9),
        createdAt: DateTime(2026, 12, 25, 10),
      );

      expect(
        sortEntries(
          entries: [second, first],
          order: EntrySortOrder.newestFirst,
        ),
        [second, first],
      );
      expect(
        sortEntries(
          entries: [second, first],
          order: EntrySortOrder.oldestFirst,
        ),
        [first, second],
      );
    });

    test('returns an empty list unchanged', () {
      expect(
        sortEntries(entries: const [], order: EntrySortOrder.oldestFirst),
        isEmpty,
      );
    });
  });
}
