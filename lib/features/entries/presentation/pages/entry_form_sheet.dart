import 'package:burrr/core/di/injection.dart';
import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/domain/usecases/add_entry.dart';
import 'package:burrr/features/entries/domain/usecases/delete_entry.dart';
import 'package:burrr/features/entries/domain/usecases/update_entry.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_bloc.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_event.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_state.dart';
import 'package:burrr/features/entries/presentation/views/entry_form_view.dart';
import 'package:burrr/features/expense_categories/domain/usecases/add_expense_category.dart';
import 'package:burrr/features/expense_categories/domain/usecases/get_expense_categories.dart';
import 'package:burrr/features/settings/domain/entities/default_entry_kind.dart';
import 'package:burrr/features/settings/domain/usecases/get_default_entry_kind.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Provides [EntryFormBloc] to [EntryFormView].
///
/// Pops with an [EntryFormResult] when saved, updated, or deleted, or `null`
/// when dismissed.
class EntryFormSheet extends StatelessWidget {
  const EntryFormSheet({
    super.key,
    this.entry,
    this.defaultKind = EntryKind.expense,
  });

  final MoneyEntry? entry;
  final EntryKind defaultKind;

  static const double _halfHeight = 0.5;
  static const double _fullHeight = 1.0;

  @override
  Widget build(BuildContext context) {
    final opensHalfHeight = entry == null && defaultKind == EntryKind.income;
    return BlocProvider(
      create: (_) => EntryFormBloc(
        addEntry: getIt<AddEntry>(),
        updateEntry: getIt<UpdateEntry>(),
        deleteEntry: getIt<DeleteEntry>(),
        getExpenseCategories: getIt<GetExpenseCategories>(),
        addExpenseCategory: getIt<AddExpenseCategory>(),
        defaultKind: defaultKind,
      )..add(EntryFormStarted(entry: entry)),
      child: opensHalfHeight
          ? DraggableScrollableSheet(
              expand: false,
              minChildSize: _halfHeight,
              snap: true,
              snapSizes: const [_halfHeight, _fullHeight],
              builder: (context, scrollController) =>
                  EntryFormView(scrollController: scrollController),
            )
          : const EntryFormView(),
    );
  }
}

/// Opens the add/edit entry form as a draggable modal bottom sheet.
///
/// Pass [entry] to edit an existing entry. New entries open at half height
/// when the saved default entry kind is income, so dragging the sheet up
/// reveals the keypad.
Future<EntryFormResult?> showEntryFormSheet(
  BuildContext context, {
  MoneyEntry? entry,
}) async {
  final defaultKind = entry == null
      ? await _readDefaultKind()
      : EntryKind.expense;
  if (!context.mounted) {
    return null;
  }
  return showModalBottomSheet<EntryFormResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => EntryFormSheet(entry: entry, defaultKind: defaultKind),
  );
}

Future<EntryKind> _readDefaultKind() async {
  final result = await getIt<GetDefaultEntryKind>()();
  return result.fold(
    (_) => EntryKind.expense,
    (kind) => switch (kind) {
      DefaultEntryKind.income => EntryKind.income,
      DefaultEntryKind.expense => EntryKind.expense,
    },
  );
}
