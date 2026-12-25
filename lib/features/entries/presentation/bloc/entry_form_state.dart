import 'package:burrr/core/error/failures.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:equatable/equatable.dart';

enum EntryFormStatus { editing, submitting, success, failure }

/// State of the new-entry form.
///
/// A single class with [copyWith] is used because the amount, time, payment
/// mode, and note stay visible while submitting or after a failure.
class EntryFormState extends Equatable {
  const EntryFormState({
    required this.occurredAt,
    this.amount = 0,
    this.paymentMode = PaymentMode.cash,
    this.note = '',
    this.status = EntryFormStatus.editing,
    this.failure,
    this.showAmountError = false,
  });

  final int amount;
  final DateTime occurredAt;
  final PaymentMode paymentMode;
  final String note;
  final EntryFormStatus status;
  final Failure? failure;
  final bool showAmountError;

  bool get isSubmitting => status == EntryFormStatus.submitting;

  static const Object _unset = Object();

  EntryFormState copyWith({
    int? amount,
    DateTime? occurredAt,
    PaymentMode? paymentMode,
    String? note,
    EntryFormStatus? status,
    Object? failure = _unset,
    bool? showAmountError,
  }) {
    return EntryFormState(
      amount: amount ?? this.amount,
      occurredAt: occurredAt ?? this.occurredAt,
      paymentMode: paymentMode ?? this.paymentMode,
      note: note ?? this.note,
      status: status ?? this.status,
      failure: identical(failure, _unset) ? this.failure : failure as Failure?,
      showAmountError: showAmountError ?? this.showAmountError,
    );
  }

  @override
  List<Object?> get props => [
    amount,
    occurredAt,
    paymentMode,
    note,
    status,
    failure,
    showAmountError,
  ];
}
