import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:equatable/equatable.dart';

sealed class EntryFormEvent extends Equatable {
  const EntryFormEvent();

  @override
  List<Object?> get props => [];
}

final class EntryFormStarted extends EntryFormEvent {
  const EntryFormStarted({this.entry});

  final MoneyEntry? entry;

  @override
  List<Object?> get props => [entry];
}

final class EntryFormDigitPressed extends EntryFormEvent {
  const EntryFormDigitPressed(this.digit);

  final int digit;

  @override
  List<Object?> get props => [digit];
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
  List<Object?> get props => [amount];
}

final class EntryFormOccurredAtChanged extends EntryFormEvent {
  const EntryFormOccurredAtChanged(this.occurredAt);

  final DateTime occurredAt;

  @override
  List<Object?> get props => [occurredAt];
}

final class EntryFormPaymentModeChanged extends EntryFormEvent {
  const EntryFormPaymentModeChanged(this.paymentMode);

  final PaymentMode paymentMode;

  @override
  List<Object?> get props => [paymentMode];
}

final class EntryFormNoteChanged extends EntryFormEvent {
  const EntryFormNoteChanged(this.note);

  final String note;

  @override
  List<Object?> get props => [note];
}

final class EntryFormKindChanged extends EntryFormEvent {
  const EntryFormKindChanged(this.kind);

  final EntryKind kind;

  @override
  List<Object?> get props => [kind];
}

final class EntryFormCategoryChanged extends EntryFormEvent {
  const EntryFormCategoryChanged(this.categoryId);

  final int categoryId;

  @override
  List<Object?> get props => [categoryId];
}

final class EntryFormCategoryDialogOpened extends EntryFormEvent {
  const EntryFormCategoryDialogOpened();
}

final class EntryFormCategoryCreated extends EntryFormEvent {
  const EntryFormCategoryCreated(this.name);

  final String name;

  @override
  List<Object?> get props => [name];
}

final class EntryFormCategoriesRetryRequested extends EntryFormEvent {
  const EntryFormCategoriesRetryRequested();
}

final class EntryFormSubmitted extends EntryFormEvent {
  const EntryFormSubmitted();
}

final class EntryFormDeleteRequested extends EntryFormEvent {
  const EntryFormDeleteRequested();
}
