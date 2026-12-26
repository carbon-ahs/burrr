import 'package:burrr/app/router/app_routes.dart';
import 'package:burrr/app/widgets/app_logo.dart';
import 'package:burrr/core/constants/app_dimensions.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/core/utils/failure_messages.dart';
import 'package:burrr/features/dashboard/domain/entities/daily_income.dart';
import 'package:burrr/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:burrr/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:burrr/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:burrr/features/dashboard/presentation/widgets/recent_payment_tile.dart';
import 'package:burrr/features/dashboard/presentation/widgets/weekly_income_chart.dart';
import 'package:burrr/features/entries/presentation/pages/entry_form_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Consumes [DashboardBloc] and draws the weekly chart and recent payments.
class DashboardView extends StatelessWidget {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const Padding(
          padding: EdgeInsets.all(AppDimensions.spacingMD),
          child: AppLogo(),
        ),
        title: const Text(AppStrings.dashboardTitle),
      ),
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
                _WeeklyIncomeCard(dailyIncome: state.dailyIncome),
                const SizedBox(height: AppDimensions.spacingXXL),
                _RecentPaymentsHeader(
                  onSeeAll: () => context.push(AppRoutes.entries),
                ),
                const SizedBox(height: AppDimensions.spacingSM),
                if (state.recentEntries.isEmpty)
                  const _EmptyPaymentsMessage()
                else
                  for (final entry in state.recentEntries)
                    Padding(
                      padding: const EdgeInsets.only(
                        bottom: AppDimensions.spacingSM,
                      ),
                      child: RecentPaymentTile(entry: entry),
                    ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEntryForm(context),
        tooltip: AppStrings.addEntry,
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _openEntryForm(BuildContext context) async {
    final bloc = context.read<DashboardBloc>();
    final saved = await showEntryFormSheet(context);
    if (saved != true || !context.mounted) {
      return;
    }
    bloc.add(const DashboardDataRequested());
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text(AppStrings.entrySaved)));
  }
}

class _WeeklyIncomeCard extends StatelessWidget {
  const _WeeklyIncomeCard({required this.dailyIncome});

  final List<DailyIncome> dailyIncome;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spacingLG),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              AppStrings.lastSevenDaysIncome,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppDimensions.spacingMD),
            SizedBox(
              height: AppDimensions.chartHeight,
              child: WeeklyIncomeChart(points: dailyIncome),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentPaymentsHeader extends StatelessWidget {
  const _RecentPaymentsHeader({required this.onSeeAll});

  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            AppStrings.recentPayments,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        TextButton(onPressed: onSeeAll, child: const Text(AppStrings.seeAll)),
      ],
    );
  }
}

class _EmptyPaymentsMessage extends StatelessWidget {
  const _EmptyPaymentsMessage();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppDimensions.spacingLG),
      child: Text(
        AppStrings.noPaymentsYet,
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
