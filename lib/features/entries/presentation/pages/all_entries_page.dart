import 'package:burrr/core/di/injection.dart';
import 'package:burrr/features/entries/domain/usecases/filter_entries.dart';
import 'package:burrr/features/entries/domain/usecases/get_all_entries.dart';
import 'package:burrr/features/entries/domain/usecases/sort_entries.dart';
import 'package:burrr/features/entries/presentation/bloc/all_entries_bloc.dart';
import 'package:burrr/features/entries/presentation/bloc/all_entries_event.dart';
import 'package:burrr/features/entries/presentation/views/all_entries_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/watch_entry_changes.dart';

/// Provides [AllEntriesBloc] to [AllEntriesView] and triggers the first load.
class AllEntriesPage extends StatelessWidget {
  const AllEntriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AllEntriesBloc>(
      create: (_) => AllEntriesBloc(
        getAllEntries: getIt<GetAllEntries>(),
        filterEntries: getIt<FilterEntries>(),
        sortEntries: getIt<SortEntries>(),
        watchEntryChanges: getIt<WatchEntryChanges>(),
      )..add(const AllEntriesDataRequested()),
      child: const AllEntriesView(),
    );
  }
}
