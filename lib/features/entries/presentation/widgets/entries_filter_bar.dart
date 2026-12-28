import 'package:burrr/core/constants/app_dimensions.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/core/utils/date_time_formatter.dart';
import 'package:burrr/features/entries/domain/entities/entry_filter.dart';
import 'package:burrr/features/entries/domain/entities/entry_kind.dart';
import 'package:burrr/features/entries/domain/entities/entry_sort_order.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Search box, filter toggle, sort toggle, and kind/date filter controls above
/// the all-entries list.
class EntriesFilterBar extends StatefulWidget {
  const EntriesFilterBar({
    super.key,
    required this.filter,
    required this.sortOrder,
    required this.onSearchChanged,
    required this.onFiltersReset,
    required this.onSortOrderToggled,
    required this.onKindChanged,
    required this.onDateRangeChanged,
  });

  final EntryFilter filter;
  final EntrySortOrder sortOrder;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onFiltersReset;
  final VoidCallback onSortOrderToggled;
  final ValueChanged<EntryKind?> onKindChanged;
  final void Function(DateTime startDate, DateTime endDate) onDateRangeChanged;

  @override
  State<EntriesFilterBar> createState() => _EntriesFilterBarState();
}

class _EntriesFilterBarState extends State<EntriesFilterBar> {
  late final TextEditingController _searchController;
  bool _showFilters = false;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.filter.searchQuery);
  }

  @override
  void didUpdateWidget(covariant EntriesFilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filter.searchQuery != widget.filter.searchQuery &&
        widget.filter.searchQuery != _searchController.text) {
      _searchController.value = TextEditingValue(
        text: widget.filter.searchQuery,
        selection: TextSelection.collapsed(
          offset: widget.filter.searchQuery.length,
        ),
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _submitSearch() {
    widget.onSearchChanged(_searchController.text.trim());
    FocusScope.of(context).unfocus();
  }

  void _toggleFilters() {
    widget.onFiltersReset();
    setState(() => _showFilters = !_showFilters);
  }

  @override
  Widget build(BuildContext context) {
    final start = widget.filter.startDate;
    final end = widget.filter.endDate;
    final dateLabel = start != null && end != null
        ? DateTimeFormatter.dateRange(start, end)
        : AppStrings.dateRangeFilter;
    final sortTooltip = widget.sortOrder == EntrySortOrder.newestFirst
        ? AppStrings.sortNewestFirstTooltip
        : AppStrings.sortOldestFirstTooltip;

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
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textInputAction: TextInputAction.search,
                  onChanged: (value) => widget.onSearchChanged(value.trim()),
                  onSubmitted: (_) => _submitSearch(),
                  decoration: const InputDecoration(
                    hintText: AppStrings.searchAmountHint,
                    isDense: true,
                  ),
                ),
              ),
              IconButton(
                tooltip: AppStrings.searchEntriesTooltip,
                icon: const Icon(Icons.search),
                onPressed: _submitSearch,
              ),
              IconButton(
                tooltip: AppStrings.filterEntriesTooltip,
                isSelected: _showFilters,
                icon: const Icon(Icons.filter_alt_outlined),
                selectedIcon: const Icon(Icons.filter_alt),
                onPressed: _toggleFilters,
              ),
              IconButton(
                tooltip: sortTooltip,
                icon: const Icon(Icons.sort),
                onPressed: widget.onSortOrderToggled,
              ),
            ],
          ),
          if (_showFilters) ...[
            const SizedBox(height: AppDimensions.spacingSM),
            Wrap(
              spacing: AppDimensions.spacingSM,
              runSpacing: AppDimensions.spacingSM,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _kindChip(label: AppStrings.allKindsFilter, kind: null),
                _kindChip(
                  label: AppStrings.incomeLabel,
                  kind: EntryKind.income,
                ),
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
          ],
        ],
      ),
    );
  }

  Widget _kindChip({required String label, required EntryKind? kind}) {
    return ChoiceChip(
      label: Text(label),
      selected: widget.filter.kind == kind,
      onSelected: (selected) {
        if (selected) {
          widget.onKindChanged(kind);
        }
      },
    );
  }

  Future<void> _pickDateRange(BuildContext context) async {
    final start = widget.filter.startDate;
    final end = widget.filter.endDate;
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
    widget.onDateRangeChanged(picked.start, picked.end);
  }
}
