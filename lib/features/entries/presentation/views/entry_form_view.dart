import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/core/constants/input_limits.dart';
import 'package:burrr/core/utils/date_time_formatter.dart';
import 'package:burrr/core/utils/failure_messages.dart';
import 'package:burrr/core/utils/money_formatter.dart';
import 'package:burrr/core/widgets/category_name_dialog.dart';
import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:burrr/features/entries/domain/entities/payment_mode.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_bloc.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_event.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_state.dart';
import 'package:burrr/features/entries/presentation/widgets/entry_keypad.dart';
import 'package:burrr/features/entries/presentation/widgets/quick_amount_chips.dart';
import 'package:burrr/features/expense_categories/domain/entities/expense_category.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Consumes [EntryFormBloc] and renders the add/edit entry form.
class EntryFormView extends StatelessWidget {
  const EntryFormView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<EntryFormBloc, EntryFormState>(
      listenWhen: (previous, current) =>
          previous.status != current.status &&
          current.status == EntryFormStatus.success,
      listener: (context, state) {
        Navigator.of(context).pop(state.result);
      },
      builder: (context, state) {
        final bloc = context.read<EntryFormBloc>();
        final failure = state.failure;
        final isLocked = state.isLocked;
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
                  state.isEditing
                      ? AppStrings.editEntryTitle
                      : AppStrings.newEntryTitle,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                SegmentedButton<EntryKind>(
                  segments: const [
                    ButtonSegment(
                      value: EntryKind.income,
                      icon: Icon(Icons.south_west),
                      label: Text(AppStrings.incomeLabel),
                    ),
                    ButtonSegment(
                      value: EntryKind.expense,
                      icon: Icon(Icons.north_east),
                      label: Text(AppStrings.expenseLabel),
                    ),
                  ],
                  selected: {state.kind},
                  onSelectionChanged: isLocked
                      ? null
                      : (selection) {
                          if (selection.isNotEmpty) {
                            bloc.add(EntryFormKindChanged(selection.first));
                          }
                        },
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
                if (state.kind == EntryKind.expense) ...[
                  const SizedBox(height: 12),
                  _CategorySection(
                    state: state,
                    enabled: !isLocked,
                    onCategoryChanged: (categoryId) =>
                        bloc.add(EntryFormCategoryChanged(categoryId)),
                    onRetry: () =>
                        bloc.add(const EntryFormCategoriesRetryRequested()),
                    onNewCategory: () => _openNewCategoryDialog(context),
                  ),
                ],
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
                _NoteField(
                  note: state.note,
                  enabled: !isLocked,
                  onChanged: (value) => bloc.add(EntryFormNoteChanged(value)),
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
                      : Text(
                          state.isEditing
                              ? AppStrings.updateEntry
                              : AppStrings.saveEntry,
                        ),
                ),
                if (state.isEditing) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: isLocked ? null : () => _confirmDelete(context),
                    icon: state.isDeleting
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.delete_outline),
                    label: const Text(AppStrings.deleteEntry),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openNewCategoryDialog(BuildContext context) async {
    final bloc = context.read<EntryFormBloc>();
    bloc.add(const EntryFormCategoryDialogOpened());
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => BlocProvider<EntryFormBloc>.value(
        value: bloc,
        child: BlocConsumer<EntryFormBloc, EntryFormState>(
          listenWhen: (previous, current) =>
              previous.categoryDialogStatus != current.categoryDialogStatus &&
              current.categoryDialogStatus ==
                  EntryFormCategoryDialogStatus.success,
          listener: (dialogContext, state) {
            Navigator.of(dialogContext).pop();
          },
          builder: (dialogContext, state) {
            final failure = state.categoryCreationFailure;
            return CategoryNameDialog(
              title: AppStrings.addCategory,
              confirmLabel: AppStrings.save,
              busy:
                  state.categoryDialogStatus ==
                  EntryFormCategoryDialogStatus.submitting,
              errorMessage: failure == null ? null : failureMessage(failure),
              onSubmit: (name) => bloc.add(EntryFormCategoryCreated(name)),
              onCancel: () => Navigator.of(dialogContext).pop(),
            );
          },
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final bloc = context.read<EntryFormBloc>();
    if (bloc.state.isLocked || !bloc.state.isEditing) {
      return;
    }
    final theme = Theme.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(AppStrings.deleteEntryConfirmTitle),
        content: const Text(AppStrings.deleteEntryConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(AppStrings.delete),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      bloc.add(const EntryFormDeleteRequested());
    }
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

class _CategorySection extends StatelessWidget {
  const _CategorySection({
    required this.state,
    required this.enabled,
    required this.onCategoryChanged,
    required this.onRetry,
    required this.onNewCategory,
  });

  final EntryFormState state;
  final bool enabled;
  final ValueChanged<int> onCategoryChanged;
  final VoidCallback onRetry;
  final VoidCallback onNewCategory;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final options = <int, String>{
      ExpenseCategory.othersId: AppStrings.othersCategoryName,
      for (final category in state.categories) category.id: category.name,
    };
    final categoryId = state.categoryId;
    if (categoryId != null && !options.containsKey(categoryId)) {
      options[categoryId] =
          state.editingEntry?.categoryName ?? AppStrings.categoryLabel;
    }
    final selectedId = categoryId != null && options.containsKey(categoryId)
        ? categoryId
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<int>(
          value: selectedId,
          decoration: InputDecoration(
            labelText: AppStrings.categoryLabel,
            errorText: state.showCategoryError
                ? AppStrings.chooseCategoryError
                : null,
          ),
          items: [
            for (final option in options.entries)
              DropdownMenuItem(value: option.key, child: Text(option.value)),
          ],
          onChanged: enabled
              ? (value) {
                  if (value != null) {
                    onCategoryChanged(value);
                  }
                }
              : null,
        ),
        if (state.categoryLoadStatus == EntryFormCategoryLoadStatus.failure)
          Row(
            children: [
              Expanded(
                child: Text(
                  AppStrings.categoriesLoadError,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
              TextButton(
                onPressed: enabled ? onRetry : null,
                child: const Text(AppStrings.retry),
              ),
            ],
          ),
        if (state.categoryLoadStatus == EntryFormCategoryLoadStatus.loading &&
            state.categories.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: LinearProgressIndicator(),
          ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: enabled ? onNewCategory : null,
            icon: const Icon(Icons.add),
            label: const Text(AppStrings.newCategory),
          ),
        ),
      ],
    );
  }
}

class _NoteField extends StatefulWidget {
  const _NoteField({
    required this.note,
    required this.enabled,
    required this.onChanged,
  });

  final String note;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  State<_NoteField> createState() => _NoteFieldState();
}

class _NoteFieldState extends State<_NoteField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.note);
  }

  @override
  void didUpdateWidget(covariant _NoteField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.note != widget.note && widget.note != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.note,
        selection: TextSelection.collapsed(offset: widget.note.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      enabled: widget.enabled,
      maxLength: InputLimits.maxNoteLength,
      onChanged: widget.onChanged,
      decoration: const InputDecoration(
        labelText: AppStrings.noteLabel,
        hintText: AppStrings.noteHint,
      ),
    );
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
