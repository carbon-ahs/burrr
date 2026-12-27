import 'package:burrr/core/constants/input_limits.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/domain/repositories/entry_repository.dart';
import 'package:dartz/dartz.dart';
import 'package:uuid/uuid.dart';

typedef IdGenerator = String Function();

/// Validates and creates a new income or expense entry.
class AddEntry {
  AddEntry(
    this._repository, {
    IdGenerator? generateId,
    DateTime Function()? clock,
  }) : _generateId = generateId ?? _generateUuid,
       _clock = clock ?? DateTime.now;

  final EntryRepository _repository;
  final IdGenerator _generateId;
  final DateTime Function() _clock;

  Future<Either<Failure, MoneyEntry>> call({
    required int amount,
    required DateTime occurredAt,
    required PaymentMode paymentMode,
    EntryKind kind = EntryKind.income,
    int? categoryId,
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

    final categoryFailure = _validateCategory(kind, categoryId);
    if (categoryFailure != null) {
      return Left(categoryFailure);
    }

    final timestamp = _clock();
    final entry = MoneyEntry(
      id: _generateId(),
      amount: amount,
      kind: kind,
      categoryId: kind == EntryKind.expense ? categoryId : null,
      occurredAt: occurredAt,
      paymentMode: paymentMode,
      note: normalizedNote,
      createdAt: timestamp,
      updatedAt: timestamp,
    );

    final result = await _repository.add(entry);
    return result.map((_) => entry);
  }

  String? _normalizeNote(String? note) {
    if (note == null) {
      return null;
    }
    final trimmed = note.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  ValidationFailure? _validateCategory(EntryKind kind, int? categoryId) {
    if (kind == EntryKind.income && categoryId != null) {
      return const ValidationFailure('Income entries cannot have a category');
    }
    if (kind == EntryKind.expense && categoryId == null) {
      return const ValidationFailure('Expense entries require a category');
    }
    return null;
  }

  static String _generateUuid() => const Uuid().v4();
}
