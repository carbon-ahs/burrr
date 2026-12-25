import 'package:bloc/bloc.dart';
import 'package:burrr/core/constants/input_limits.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/domain/usecases/add_entry.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_event.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_state.dart';

/// Drives the new-entry bottom sheet: amount entry, optional details, and save.
class EntryFormBloc extends Bloc<EntryFormEvent, EntryFormState> {
  EntryFormBloc({required AddEntry addEntry, DateTime Function()? clock})
    : _addEntry = addEntry,
      super(EntryFormState(occurredAt: (clock ?? DateTime.now)())) {
    on<EntryFormDigitPressed>(_onDigitPressed);
    on<EntryFormDoubleZeroPressed>(_onDoubleZeroPressed);
    on<EntryFormBackspacePressed>(_onBackspacePressed);
    on<EntryFormClearPressed>(_onClearPressed);
    on<EntryFormQuickAmountAdded>(_onQuickAmountAdded);
    on<EntryFormOccurredAtChanged>(_onOccurredAtChanged);
    on<EntryFormPaymentModeChanged>(_onPaymentModeChanged);
    on<EntryFormNoteChanged>(_onNoteChanged);
    on<EntryFormSubmitted>(_onSubmitted);
  }

  final AddEntry _addEntry;

  bool _canEdit(EntryFormState state) {
    return state.status != EntryFormStatus.submitting &&
        state.status != EntryFormStatus.success;
  }

  EntryFormState _editedState(
    EntryFormState state, {
    int? amount,
    DateTime? occurredAt,
    PaymentMode? paymentMode,
    String? note,
  }) {
    return state.copyWith(
      amount: amount,
      occurredAt: occurredAt,
      paymentMode: paymentMode,
      note: note,
      status: EntryFormStatus.editing,
      failure: null,
      showAmountError: false,
    );
  }

  int _capAmount(int value) {
    return value > InputLimits.maxAmount ? InputLimits.maxAmount : value;
  }

  void _onDigitPressed(
    EntryFormDigitPressed event,
    Emitter<EntryFormState> emit,
  ) {
    if (!_canEdit(state)) {
      return;
    }
    emit(
      _editedState(state, amount: _capAmount(state.amount * 10 + event.digit)),
    );
  }

  void _onDoubleZeroPressed(
    EntryFormDoubleZeroPressed event,
    Emitter<EntryFormState> emit,
  ) {
    if (!_canEdit(state)) {
      return;
    }
    emit(_editedState(state, amount: _capAmount(state.amount * 100)));
  }

  void _onBackspacePressed(
    EntryFormBackspacePressed event,
    Emitter<EntryFormState> emit,
  ) {
    if (!_canEdit(state)) {
      return;
    }
    emit(_editedState(state, amount: state.amount ~/ 10));
  }

  void _onClearPressed(
    EntryFormClearPressed event,
    Emitter<EntryFormState> emit,
  ) {
    if (!_canEdit(state)) {
      return;
    }
    emit(_editedState(state, amount: 0));
  }

  void _onQuickAmountAdded(
    EntryFormQuickAmountAdded event,
    Emitter<EntryFormState> emit,
  ) {
    if (!_canEdit(state)) {
      return;
    }
    emit(_editedState(state, amount: _capAmount(state.amount + event.amount)));
  }

  void _onOccurredAtChanged(
    EntryFormOccurredAtChanged event,
    Emitter<EntryFormState> emit,
  ) {
    if (!_canEdit(state)) {
      return;
    }
    emit(_editedState(state, occurredAt: event.occurredAt));
  }

  void _onPaymentModeChanged(
    EntryFormPaymentModeChanged event,
    Emitter<EntryFormState> emit,
  ) {
    if (!_canEdit(state)) {
      return;
    }
    emit(_editedState(state, paymentMode: event.paymentMode));
  }

  void _onNoteChanged(
    EntryFormNoteChanged event,
    Emitter<EntryFormState> emit,
  ) {
    if (!_canEdit(state)) {
      return;
    }
    emit(_editedState(state, note: event.note));
  }

  Future<void> _onSubmitted(
    EntryFormSubmitted event,
    Emitter<EntryFormState> emit,
  ) async {
    if (!_canEdit(state)) {
      return;
    }

    if (state.amount <= 0) {
      emit(
        state.copyWith(
          status: EntryFormStatus.editing,
          failure: null,
          showAmountError: true,
        ),
      );
      return;
    }

    final submitting = state.copyWith(
      status: EntryFormStatus.submitting,
      failure: null,
      showAmountError: false,
    );
    emit(submitting);

    final result = await _addEntry(
      amount: state.amount,
      occurredAt: state.occurredAt,
      paymentMode: state.paymentMode,
      note: state.note,
    );

    result.fold((failure) {
      addError(failure);
      emit(
        submitting.copyWith(status: EntryFormStatus.failure, failure: failure),
      );
    }, (_) => emit(submitting.copyWith(status: EntryFormStatus.success)));
  }
}
