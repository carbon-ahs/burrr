import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:equatable/equatable.dart';

sealed class EntryFormEvent extends Equatable {
  const EntryFormEvent();

  @override
  List<Object> get props => [];
}

final class EntryFormDigitPressed extends EntryFormEvent {
  const EntryFormDigitPressed(this.digit);

  final int digit;

  @override
  List<Object> get props => [digit];
}

final class EntryFormDoubleZeroPressed extends EntryFormEvent {
  const EntryFormDoubleZeroPressed();
}

final class EntryFormBackspacePressed extends EntryFormEvent {
  const EntryFormBackspacePressed();
}

final class EntryFormClearPressed extends EntryFormEvent {
  const EntryFormClearPressed();
}

final class EntryFormQuickAmountAdded extends EntryFormEvent {
  const EntryFormQuickAmountAdded(this.amount);

  final int amount;

  @override
  List<Object> get props => [amount];
}

final class EntryFormOccurredAtChanged extends EntryFormEvent {
  const EntryFormOccurredAtChanged(this.occurredAt);

  final DateTime occurredAt;

  @override
  List<Object> get props => [occurredAt];
}

final class EntryFormPaymentModeChanged extends EntryFormEvent {
  const EntryFormPaymentModeChanged(this.paymentMode);

  final PaymentMode paymentMode;

  @override
  List<Object> get props => [paymentMode];
}

final class EntryFormNoteChanged extends EntryFormEvent {
  const EntryFormNoteChanged(this.note);

  final String note;

  @override
  List<Object> get props => [note];
}

final class EntryFormSubmitted extends EntryFormEvent {
  const EntryFormSubmitted();
}
