import 'package:burrr/core/di/injection.dart';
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
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Provides [EntryFormBloc] to [EntryFormView].
///
/// Pops with an [EntryFormResult] when saved, updated, or deleted, or `null`
/// when dismissed.
class EntryFormSheet extends StatelessWidget {
  const EntryFormSheet({super.key, this.entry});

  final MoneyEntry? entry;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => EntryFormBloc(
        addEntry: getIt<AddEntry>(),
        updateEntry: getIt<UpdateEntry>(),
        deleteEntry: getIt<DeleteEntry>(),
        getExpenseCategories: getIt<GetExpenseCategories>(),
        addExpenseCategory: getIt<AddExpenseCategory>(),
      )..add(EntryFormStarted(entry: entry)),
      child: const EntryFormView(),
    );
  }
}

/// Opens the add/edit entry form as a draggable modal bottom sheet.
///
/// Pass [entry] to edit an existing entry.
Future<EntryFormResult?> showEntryFormSheet(
  BuildContext context, {
  MoneyEntry? entry,
}) {
  return showModalBottomSheet<EntryFormResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => EntryFormSheet(entry: entry),
  );
}
