import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/domain/usecases/add_entry.dart';
import 'package:dartz/dartz.dart';

/// Saves an entry typed into the home screen widget.
///
/// Widget entries default to income, cash, the current time and no note.
class AddQuickEntry {
  AddQuickEntry(this._addEntry, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AddEntry _addEntry;
  final DateTime Function() _clock;

  Future<Either<Failure, MoneyEntry>> call({required int amount}) {
    return _addEntry(
      amount: amount,
      occurredAt: _clock(),
      paymentMode: PaymentMode.cash,
    );
  }
}
