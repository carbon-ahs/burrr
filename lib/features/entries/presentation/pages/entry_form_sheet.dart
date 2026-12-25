import 'package:burrr/core/di/injection.dart';
import 'package:burrr/features/entries/domain/usecases/add_entry.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_bloc.dart';
import 'package:burrr/features/entries/presentation/views/entry_form_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Provides [EntryFormBloc] to [EntryFormView].
///
/// Returns `true` from [Navigator.pop] when an entry is saved.
class EntryFormSheet extends StatelessWidget {
  const EntryFormSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => EntryFormBloc(addEntry: getIt<AddEntry>()),
      child: const EntryFormView(),
    );
  }
}

/// Opens the new-entry form as a draggable modal bottom sheet.
Future<bool?> showEntryFormSheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const EntryFormSheet(),
  );
}
