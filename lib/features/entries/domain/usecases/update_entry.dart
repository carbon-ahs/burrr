import 'package:burrr/core/constants/input_limits.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/domain/repositories/entry_repository.dart';
import 'package:dartz/dartz.dart';

/// Validates and updates an existing entry.
///
/// Saving unchanged field values is a no-op: the original entry is returned
/// and the repository is not called, so `updated_at` stays untouched.
class UpdateEntry {
  UpdateEntry(this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final EntryRepository _repository;
  final DateTime Function() _clock;

  Future<Either<Failure, MoneyEntry>> call({
    required MoneyEntry original,
    required int amount,
    required DateTime occurredAt,
    required EntryKind kind,
    int? categoryId,
    required PaymentMode paymentMode,
    String? note,
  }) async {
    if (amount <= 0) {
      return const Left(ValidationFailure('Amount must be greater than zero'));
    }

    final normalizedNote = _normalizeNote(note);
    if (normalizedNote != null &&
        normalizedNote.length > InputLimits.maxNoteLength) {
      return const Left(ValidationFailure('Note is too long'));
    }

    if (kind == EntryKind.income && categoryId != null) {
      return const Left(
        ValidationFailure('Income entries cannot have a category'),
      );
    }
    if (kind == EntryKind.expense && categoryId == null) {
      return const Left(
        ValidationFailure('Expense entries require a category'),
      );
    }

    final normalizedCategoryId = kind == EntryKind.expense ? categoryId : null;
    final unchanged =
        amount == original.amount &&
        occurredAt.millisecondsSinceEpoch ==
            original.occurredAt.millisecondsSinceEpoch &&
        kind == original.kind &&
        normalizedCategoryId == original.categoryId &&
        paymentMode == original.paymentMode &&
        normalizedNote == _normalizeNote(original.note);
    if (unchanged) {
      return Right(original);
    }

    final updatedEntry = MoneyEntry(
      id: original.id,
      amount: amount,
      kind: kind,
      categoryId: normalizedCategoryId,
      occurredAt: occurredAt,
      paymentMode: paymentMode,
      note: normalizedNote,
      createdAt: original.createdAt,
      updatedAt: _clock(),
      deletedAt: original.deletedAt,
    );

    final result = await _repository.update(updatedEntry);
    return result.map((_) => updatedEntry);
  }

  String? _normalizeNote(String? note) {
    if (note == null) {
      return null;
    }
    final trimmed = note.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
