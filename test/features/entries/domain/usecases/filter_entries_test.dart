import 'package:burrr/features/entries/domain/entities/entry_filter.dart';
import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/domain/usecases/filter_entries.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(FilterEntries, () {
    const filterEntries = FilterEntries();

    MoneyEntry entry({
      required String id,
      required DateTime occurredAt,
      EntryKind kind = EntryKind.income,
    }) {
      return MoneyEntry(
        id: id,
        amount: 1000,
        kind: kind,
        occurredAt: occurredAt,
        paymentMode: PaymentMode.cash,
        createdAt: occurredAt,
        updatedAt: occurredAt,
      );
    }

    test('returns all entries in order when no filter is set', () {
      final income = entry(id: 'income', occurredAt: DateTime(2026, 12, 25, 9));
      final expense = entry(
        id: 'expense',
        occurredAt: DateTime(2026, 12, 20, 9),
        kind: EntryKind.expense,
      );

      final result = filterEntries(
        entries: [income, expense],
        filter: const EntryFilter(),
      );

      expect(result, [income, expense]);
    });

    test('filters by income and expense kind', () {
      final income = entry(id: 'income', occurredAt: DateTime(2026, 12, 25, 9));
      final expense = entry(
        id: 'expense',
        occurredAt: DateTime(2026, 12, 24, 9),
        kind: EntryKind.expense,
      );

      expect(
        filterEntries(
          entries: [income, expense],
          filter: const EntryFilter(kind: EntryKind.income),
        ),
        [income],
      );
      expect(
        filterEntries(
          entries: [income, expense],
          filter: const EntryFilter(kind: EntryKind.expense),
        ),
        [expense],
      );
    });

    test('includes both range boundary days and excludes outside entries', () {
      final before = entry(
        id: 'before',
        occurredAt: DateTime(2026, 12, 24, 23, 59, 59),
      );
      final startOfRange = entry(
        id: 'start',
        occurredAt: DateTime(2026, 12, 25),
      );
      final endOfRange = entry(
        id: 'end',
        occurredAt: DateTime(2026, 12, 27, 23, 59, 59),
      );
      final after = entry(id: 'after', occurredAt: DateTime(2026, 12, 28));

      final result = filterEntries(
        entries: [before, startOfRange, endOfRange, after],
        filter: EntryFilter(
          startDate: DateTime(2026, 12, 25),
          endDate: DateTime(2026, 12, 27),
        ),
      );

      expect(result, [startOfRange, endOfRange]);
    });

    test('leaves an open bound when only one date is set', () {
      final early = entry(id: 'early', occurredAt: DateTime(2026, 12, 20, 9));
      final late = entry(id: 'late', occurredAt: DateTime(2026, 12, 25, 9));

      expect(
        filterEntries(
          entries: [early, late],
          filter: EntryFilter(startDate: DateTime(2026, 12, 24)),
        ),
        [late],
      );
      expect(
        filterEntries(
          entries: [early, late],
          filter: EntryFilter(endDate: DateTime(2026, 12, 21)),
        ),
        [early],
      );
    });

    test('combines kind and date range filters', () {
      final matching = entry(
        id: 'matching',
        occurredAt: DateTime(2026, 12, 25, 9),
        kind: EntryKind.expense,
      );
      final wrongKind = entry(
        id: 'wrong-kind',
        occurredAt: DateTime(2026, 12, 25, 8),
      );
      final wrongDate = entry(
        id: 'wrong-date',
        occurredAt: DateTime(2026, 12, 20, 9),
        kind: EntryKind.expense,
      );

      final result = filterEntries(
        entries: [matching, wrongKind, wrongDate],
        filter: EntryFilter(
          kind: EntryKind.expense,
          startDate: DateTime(2026, 12, 24),
          endDate: DateTime(2026, 12, 26),
        ),
      );

      expect(result, [matching]);
    });

    test('returns no entries when the range is reversed', () {
      final first = entry(id: 'first', occurredAt: DateTime(2026, 12, 25, 9));

      final result = filterEntries(
        entries: [first],
        filter: EntryFilter(
          startDate: DateTime(2026, 12, 27),
          endDate: DateTime(2026, 12, 25),
        ),
      );

      expect(result, isEmpty);
    });
  });
}
