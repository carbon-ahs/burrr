import 'package:burrr/core/di/injection.dart';
import 'package:burrr/features/dashboard/domain/usecases/get_last_seven_days_summary.dart';
import 'package:burrr/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:burrr/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:burrr/features/dashboard/presentation/views/dashboard_view.dart';
import 'package:burrr/features/entries/domain/usecases/get_recent_entries.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../entries/domain/usecases/watch_entry_changes.dart';

/// Provides [DashboardBloc] to [DashboardView] and triggers the first load.
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<DashboardBloc>(
      create: (_) => DashboardBloc(
        getLastSevenDaysSummary: getIt<GetLastSevenDaysSummary>(),
        getRecentEntries: getIt<GetRecentEntries>(),
        watchEntryChanges: getIt<WatchEntryChanges>(),
      )..add(const DashboardDataRequested()),
      child: const DashboardView(),
    );
  }
}
