import 'package:burrr/core/constants/app_dimensions.dart';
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
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var index = 0; index < amounts.length; index++) ...[
            if (index > 0) const SizedBox(width: AppDimensions.spacingSM),
            ActionChip(
              label: Text(AppStrings.quickAmountLabel(amounts[index])),
              onPressed: enabled
                  ? () => onAmountSelected(amounts[index])
                  : null,
            ),
          ],
        ],
      ),
    );
  }
}
