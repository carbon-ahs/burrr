import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/core/constants/input_limits.dart';
import 'package:burrr/core/utils/date_time_formatter.dart';
import 'package:burrr/core/utils/failure_messages.dart';
import 'package:burrr/core/utils/money_formatter.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_bloc.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_event.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_state.dart';
import 'package:burrr/features/entries/presentation/widgets/entry_keypad.dart';
import 'package:burrr/features/entries/presentation/widgets/quick_amount_chips.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Consumes [EntryFormBloc] and renders the new-entry form.
class EntryFormView extends StatelessWidget {
  const EntryFormView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<EntryFormBloc, EntryFormState>(
      listener: (context, state) {
        if (state.status == EntryFormStatus.success) {
          Navigator.of(context).pop(true);
        }
      },
      builder: (context, state) {
        final bloc = context.read<EntryFormBloc>();
        final failure = state.failure;
        final isLocked =
            state.status == EntryFormStatus.submitting ||
            state.status == EntryFormStatus.success;
        final theme = Theme.of(context);

        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  AppStrings.newEntryTitle,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                _AmountDisplay(
                  amount: state.amount,
                  showClear: state.amount > 0 && !isLocked,
                  onClear: () => bloc.add(const EntryFormClearPressed()),
                ),
                if (state.showAmountError)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      AppStrings.amountRequiredError,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                if (failure != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      failureMessage(failure),
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                const SizedBox(height: 12),
                QuickAmountChips(
                  enabled: !isLocked,
                  onAmountSelected: (amount) =>
                      bloc.add(EntryFormQuickAmountAdded(amount)),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.schedule),
                      label: Text(
                        DateTimeFormatter.shortDateTime(state.occurredAt),
                      ),
                      onPressed: isLocked
                          ? null
                          : () => _pickOccurredAt(
                              context,
                              bloc,
                              state.occurredAt,
                            ),
                    ),
                    DropdownButton<PaymentMode>(
                      value: state.paymentMode,
                      onChanged: isLocked
                          ? null
                          : (mode) {
                              if (mode != null) {
                                bloc.add(EntryFormPaymentModeChanged(mode));
                              }
                            },
                      items: [
                        for (final mode in PaymentMode.values)
                          DropdownMenuItem(
                            value: mode,
                            child: Text(_paymentModeLabel(mode)),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  enabled: !isLocked,
                  maxLength: InputLimits.maxNoteLength,
                  onChanged: (value) => bloc.add(EntryFormNoteChanged(value)),
                  decoration: const InputDecoration(
                    labelText: AppStrings.noteLabel,
                    hintText: AppStrings.noteHint,
                  ),
                ),
                const SizedBox(height: 4),
                EntryKeypad(
                  enabled: !isLocked,
                  onDigitPressed: (digit) =>
                      bloc.add(EntryFormDigitPressed(digit)),
                  onDoubleZeroPressed: () =>
                      bloc.add(const EntryFormDoubleZeroPressed()),
                  onBackspacePressed: () =>
                      bloc.add(const EntryFormBackspacePressed()),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: isLocked
                      ? null
                      : () => bloc.add(const EntryFormSubmitted()),
                  child: state.isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text(AppStrings.saveEntry),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickOccurredAt(
    BuildContext context,
    EntryFormBloc bloc,
    DateTime current,
  ) async {
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !context.mounted) {
      return;
    }

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null || !context.mounted) {
      return;
    }

    bloc.add(
      EntryFormOccurredAtChanged(
        DateTime(date.year, date.month, date.day, time.hour, time.minute),
      ),
    );
  }

  String _paymentModeLabel(PaymentMode mode) {
    return switch (mode) {
      PaymentMode.cash => AppStrings.paymentModeCash,
      PaymentMode.card => AppStrings.paymentModeCard,
      PaymentMode.mobileBanking => AppStrings.paymentModeMobileBanking,
    };
  }
}

class _AmountDisplay extends StatelessWidget {
  const _AmountDisplay({
    required this.amount,
    required this.showClear,
    required this.onClear,
  });

  final int amount;
  final bool showClear;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            MoneyFormatter.format(amount),
            style: Theme.of(
              context,
            ).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        if (showClear)
          TextButton(onPressed: onClear, child: const Text(AppStrings.clear)),
      ],
    );
  }
}
