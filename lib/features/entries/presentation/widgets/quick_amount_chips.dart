import 'package:burrr/core/constants/app_strings.dart';
import 'package:flutter/material.dart';

/// One-tap chips that add a preset amount to the current entry.
class QuickAmountChips extends StatelessWidget {
  const QuickAmountChips({
    super.key,
    required this.onAmountSelected,
    this.enabled = true,
  });

  final ValueChanged<int> onAmountSelected;
  final bool enabled;

  static const List<int> amounts = [1000, 500, 200, 100, 50];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final amount in amounts)
          ActionChip(
            label: Text(AppStrings.quickAmountLabel(amount)),
            onPressed: enabled ? () => onAmountSelected(amount) : null,
          ),
      ],
    );
  }
}
