import 'package:burrr/app/widgets/rotating_logo.dart';
import 'package:burrr/core/constants/app_assets.dart';
import 'package:burrr/core/constants/app_dimensions.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/core/utils/failure_messages.dart';
import 'package:burrr/features/entries/domain/entities/money_entry.dart';
import 'package:burrr/features/entries/presentation/bloc/all_entries_bloc.dart';
import 'package:burrr/features/entries/presentation/bloc/all_entries_event.dart';
import 'package:burrr/features/entries/presentation/bloc/all_entries_state.dart';
import 'package:burrr/features/entries/presentation/bloc/entry_form_state.dart';
import 'package:burrr/features/entries/presentation/pages/entry_form_sheet.dart';
import 'package:burrr/features/entries/presentation/widgets/entries_filter_bar.dart';
import 'package:burrr/features/entries/presentation/widgets/entry_payment_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';

import '../../../../app/widgets/burrr_app_bar.dart';

/// Consumes [AllEntriesBloc] and lists entries with kind and date
/// filters.
class AllEntriesView extends StatelessWidget {
  const AllEntriesView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BurrrAppBar(title: AppStrings.allEntriesTitle),
      body: BlocBuilder<AllEntriesBloc, AllEntriesState>(
        builder: (context, state) {
          final bloc = context.read<AllEntriesBloc>();
          final failure = state.failure;

          if (state.status == AllEntriesStatus.initial ||
              (state.status == AllEntriesStatus.loading &&
                  state.entries.isEmpty)) {
            return const Center(child: RotatingLogo());
          }

          if (state.status == AllEntriesStatus.failure &&
              state.entries.isEmpty &&
              failure != null) {
            return _ErrorView(
              message: failureMessage(failure),
              onRetry: () => bloc.add(const AllEntriesDataRequested()),
            );
          }

          return Column(
            children: [
              EntriesFilterBar(
                filter: state.filter,
                sortOrder: state.sortOrder,
                onSearchChanged: (query) =>
                    bloc.add(AllEntriesSearchQueryChanged(query)),
                onFiltersReset: () => bloc.add(const AllEntriesFiltersReset()),
                onSortOrderToggled: () =>
                    bloc.add(const AllEntriesSortOrderToggled()),
                onKindChanged: (kind) =>
                    bloc.add(AllEntriesKindFilterChanged(kind)),
                onDateRangeChanged: (startDate, endDate) => bloc.add(
                  AllEntriesDateRangeFilterChanged(
                    startDate: startDate,
                    endDate: endDate,
                  ),
                ),
              ),
              Expanded(
                child: state.entries.isEmpty
                    ? _EmptyEntriesView(isFiltered: state.filter.isActive)
                    : ListView.separated(
                        padding: const EdgeInsets.all(AppDimensions.spacingLG),
                        itemCount: state.entries.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppDimensions.spacingSM),
                        itemBuilder: (context, index) {
                          final entry = state.entries[index];
                          return EntryPaymentTile(
                            entry: entry,
                            onTap: () => _openEntryForm(context, entry),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openEntryForm(BuildContext context, MoneyEntry entry) async {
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

class _EmptyEntriesView extends StatelessWidget {
  const _EmptyEntriesView({required this.isFiltered});

  final bool isFiltered;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spacingLG),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isFiltered) ...[
              SvgPicture.asset(
                AppAssets.brokenDentalToolsSvg,
                width: AppDimensions.emptyStateImageSize,
                height: AppDimensions.emptyStateImageSize,
                colorFilter: ColorFilter.mode(
                  Theme.of(context).colorScheme.onSurface,
                  BlendMode.srcIn,
                ),
                semanticsLabel: AppStrings.noMatchingEntriesImageLabel,
              ),
              const SizedBox(height: AppDimensions.spacingMD),
            ],
            Text(
              isFiltered
                  ? AppStrings.noMatchingEntries
                  : AppStrings.noEntriesYet,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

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
