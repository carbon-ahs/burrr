import 'package:burrr/core/constants/app_dimensions.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/core/utils/date_time_formatter.dart';
import 'package:burrr/features/entries/domain/entities/entry_filter.dart';
import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:flutter/material.dart';

/// Kind and date-range filter controls above the all-entries list.
class EntriesFilterBar extends StatelessWidget {
  const EntriesFilterBar({
    super.key,
    required this.filter,
    required this.onKindChanged,
    required this.onDateRangeChanged,
    required this.onClear,
  });

  final EntryFilter filter;
  final ValueChanged<EntryKind?> onKindChanged;
  final void Function(DateTime startDate, DateTime endDate) onDateRangeChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final start = filter.startDate;
    final end = filter.endDate;
    final dateLabel = start != null && end != null
        ? DateTimeFormatter.dateRange(start, end)
        : AppStrings.dateRangeFilter;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.spacingLG,
        AppDimensions.spacingMD,
        AppDimensions.spacingLG,
        AppDimensions.spacingSM,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppDimensions.spacingSM,
            runSpacing: AppDimensions.spacingSM,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _kindChip(label: AppStrings.allKindsFilter, kind: null),
              _kindChip(label: AppStrings.incomeLabel, kind: EntryKind.income),
              _kindChip(
                label: AppStrings.expenseLabel,
                kind: EntryKind.expense,
              ),
              FilterChip(
                avatar: const Icon(Icons.date_range),
                label: Text(dateLabel),
                selected: start != null && end != null,
                onSelected: (_) => _pickDateRange(context),
              ),
            ],
          ),
          if (filter.isActive)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onClear,
                child: const Text(AppStrings.clearFilters),
              ),
            ),
        ],
      ),
    );
  }

  Widget _kindChip({required String label, required EntryKind? kind}) {
    return ChoiceChip(
      label: Text(label),
      selected: filter.kind == kind,
      onSelected: (selected) {
        if (selected) {
          onKindChanged(kind);
        }
      },
    );
  }

  Future<void> _pickDateRange(BuildContext context) async {
    final start = filter.startDate;
    final end = filter.endDate;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
      initialDateRange: start != null && end != null
          ? DateTimeRange(start: start, end: end)
          : null,
      helpText: AppStrings.dateRangeFilter,
      saveText: AppStrings.applyFilters,
    );
    if (picked == null) {
      return;
    }
    onDateRangeChanged(picked.start, picked.end);
  }
}
