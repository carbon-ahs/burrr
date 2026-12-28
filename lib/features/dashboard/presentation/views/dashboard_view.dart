import 'package:burrr/app/router/app_routes.dart';
import 'package:burrr/core/constants/app_dimensions.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/core/utils/failure_messages.dart';
import 'package:burrr/core/utils/money_formatter.dart';
import 'package:burrr/features/dashboard/domain/entities/weekly_summary.dart';
import 'package:burrr/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:burrr/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:burrr/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:burrr/features/dashboard/presentation/widgets/recent_payment_tile.dart';
import 'package:burrr/features/dashboard/presentation/widgets/weekly_income_chart.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_state.dart';
import 'package:burrr/features/entries/presentation/pages/entry_form_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/widgets/burrr_app_bar.dart';

/// Consumes [DashboardBloc] and draws the summary cards, chart, and recent
/// entries.
class DashboardView extends StatelessWidget {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Scaffold(
      appBar: const BurrrAppBar(title: AppStrings.dashboardTitle),
      body: BlocBuilder<DashboardBloc, DashboardState>(
        builder: (context, state) {
          final bloc = context.read<DashboardBloc>();

          if (state.status == DashboardStatus.initial ||
              (state.status == DashboardStatus.loading && !state.hasData)) {
            return const Center(child: CircularProgressIndicator());
          }

          final failure = state.failure;
          if (state.status == DashboardStatus.failure &&
              !state.hasData &&
              failure != null) {
            return _FullScreenError(
              message: failureMessage(failure),
              onRetry: () => bloc.add(const DashboardDataRequested()),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppDimensions.spacingLG),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (failure != null) ...[
                  _ErrorBanner(
                    message: failureMessage(failure),
                    onRetry: () => bloc.add(const DashboardDataRequested()),
                  ),
                  const SizedBox(height: AppDimensions.spacingMD),
                ],
                _WeeklySummaryCard(summary: state.summary),
                const SizedBox(height: AppDimensions.spacingSM),
                _SummaryCards(summary: state.summary),
                const SizedBox(height: AppDimensions.spacingXXL),
                _RecentEntriesHeader(
                  onSeeAll: () => context.go(AppRoutes.entries),
                ),
                const SizedBox(height: AppDimensions.spacingSM),
                if (state.recentEntries.isEmpty)
                  const _EmptyEntriesMessage()
                else
                  for (final entry in state.recentEntries)
                    Padding(
                      padding: const EdgeInsets.only(
                        bottom: AppDimensions.spacingSM,
                      ),
                      child: RecentPaymentTile(
                        entry: entry,
                        onTap: () => _openEntryForm(context, entry: entry),
                      ),
                    ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: colorScheme.secondary,
        foregroundColor: colorScheme.onSecondary,
        shape: const CircleBorder(),
        elevation: AppDimensions.fabElevation,
        onPressed: () => _openEntryForm(context),
        tooltip: AppStrings.addEntry,
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _openEntryForm(BuildContext context, {MoneyEntry? entry}) async {
    final result = await showEntryFormSheet(context, entry: entry);
    if (result == null || !context.mounted) {
      return;
    }
    final message = switch (result) {
      EntryFormResult.saved => AppStrings.entrySaved,
      EntryFormResult.updated => AppStrings.entryUpdated,
      EntryFormResult.deleted => AppStrings.entryDeleted,
    };
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _SummaryCards extends StatelessWidget {
  const _SummaryCards({required this.summary});

  final WeeklySummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final colorScheme = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      color: colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spacingXS),
        child: Row(
          // spacing: AppDimensions.spacingXS,
          children: [
            Expanded(
              child: _SummaryCard(
                label: AppStrings.summaryIncome,
                amount: MoneyFormatter.format(summary.totalIncome),
              ),
            ),
            const SizedBox(width: AppDimensions.spacingSM),
            Expanded(
              child: _SummaryCard(
                label: AppStrings.summaryExpenses,
                amount: MoneyFormatter.format(summary.totalExpense),
              ),
            ),
            const SizedBox(width: AppDimensions.spacingSM),
            Expanded(
              child: _SummaryCard(
                label: AppStrings.summaryNet,
                amount: MoneyFormatter.formatNet(summary.totalNet),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.label, required this.amount});

  final String label;
  final String amount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spacingMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(
              amount,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeeklySummaryCard extends StatelessWidget {
  const _WeeklySummaryCard({required this.summary});

  final WeeklySummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final colorScheme = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      color: colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spacingLG),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              AppStrings.lastSevenDaysSummary,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppDimensions.spacingMD),
            SizedBox(
              height: AppDimensions.chartHeight,
              child: WeeklyIncomeChart(points: summary.days),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentEntriesHeader extends StatelessWidget {
  const _RecentEntriesHeader({required this.onSeeAll});

  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            AppStrings.recentEntries,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        TextButton(onPressed: onSeeAll, child: const Text(AppStrings.seeAll)),
      ],
    );
  }
}

class _EmptyEntriesMessage extends StatelessWidget {
  const _EmptyEntriesMessage();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppDimensions.spacingLG),
      child: Text(
        AppStrings.noEntriesYet,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }
}

class _FullScreenError extends StatelessWidget {
  const _FullScreenError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spacingLG),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: AppDimensions.spacingMD),
            FilledButton(
              onPressed: onRetry,
              child: const Text(AppStrings.retry),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spacingMD),
        child: Row(
          children: [
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: theme.colorScheme.onErrorContainer),
              ),
            ),
            TextButton(onPressed: onRetry, child: const Text(AppStrings.retry)),
          ],
        ),
      ),
    );
  }
}
