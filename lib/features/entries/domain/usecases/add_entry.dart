import 'package:burrr/core/constants/input_limits.dart';
import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/domain/entities/income_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/domain/repositories/entry_repository.dart';
import 'package:dartz/dartz.dart';
import 'package:uuid/uuid.dart';

typedef IdGenerator = String Function();

/// Validates and creates a new income entry.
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

  Future<Either<Failure, IncomeEntry>> call({
    required int amount,
    required DateTime occurredAt,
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

    final timestamp = _clock();
    final entry = IncomeEntry(
      id: _generateId(),
      amount: amount,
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

  static String _generateUuid() => const Uuid().v4();
}
