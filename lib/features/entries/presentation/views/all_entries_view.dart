import 'package:burrr/core/constants/app_dimensions.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/core/utils/failure_messages.dart';
import 'package:burrr/features/entries/presentation/bloc/all_entries_bloc.dart';
import 'package:burrr/features/entries/presentation/bloc/all_entries_event.dart';
import 'package:burrr/features/entries/presentation/bloc/all_entries_state.dart';
import 'package:burrr/features/entries/presentation/widgets/entry_payment_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Consumes [AllEntriesBloc] and lists every active payment.
class AllEntriesView extends StatelessWidget {
  const AllEntriesView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.allPaymentsTitle)),
      body: BlocBuilder<AllEntriesBloc, AllEntriesState>(
        builder: (context, state) {
          final bloc = context.read<AllEntriesBloc>();
          final failure = state.failure;

          if (state.status == AllEntriesStatus.initial ||
              (state.status == AllEntriesStatus.loading &&
                  state.entries.isEmpty)) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.status == AllEntriesStatus.failure &&
              state.entries.isEmpty &&
              failure != null) {
            return _ErrorView(
              message: failureMessage(failure),
              onRetry: () => bloc.add(const AllEntriesDataRequested()),
            );
          }

          if (state.entries.isEmpty) {
            return const Center(child: Text(AppStrings.noPaymentsYet));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(AppDimensions.spacingLG),
            itemCount: state.entries.length,
            separatorBuilder: (_, _) =>
                const SizedBox(height: AppDimensions.spacingSM),
            itemBuilder: (context, index) =>
                EntryPaymentTile(entry: state.entries[index]),
          );
        },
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
