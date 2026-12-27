import 'package:burrr/core/constants/app_dimensions.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:flutter/material.dart';

/// Numeric keypad shown inside the entry form sheet.
class EntryKeypad extends StatelessWidget {
  const EntryKeypad({
    super.key,
    required this.onDigitPressed,
    required this.onDoubleZeroPressed,
    required this.onBackspacePressed,
    this.enabled = true,
  });

  final ValueChanged<int> onDigitPressed;
  final VoidCallback onDoubleZeroPressed;
  final VoidCallback onBackspacePressed;
  final bool enabled;

  static const List<List<int>> _digitRows = [
    [1, 2, 3],
    [4, 5, 6],
    [7, 8, 9],
  ];

  @override
  Widget build(BuildContext context) {
    final digitStyle = Theme.of(context).textTheme.titleLarge;

    return Column(
      children: [
        for (final row in _digitRows)
          Row(
            children: [
              for (final digit in row)
                Expanded(
                  child: _KeypadButton(
                    onPressed: enabled ? () => onDigitPressed(digit) : null,
                    child: Text(AppStrings.digit(digit), style: digitStyle),
                  ),
                ),
            ],
          ),
        Row(
          children: [
            Expanded(
              child: _KeypadButton(
                onPressed: enabled ? onDoubleZeroPressed : null,
                child: Text(AppStrings.keyDoubleZero, style: digitStyle),
              ),
            ),
            Expanded(
              child: _KeypadButton(
                onPressed: enabled ? () => onDigitPressed(0) : null,
                child: Text(AppStrings.digit(0), style: digitStyle),
              ),
            ),
            Expanded(
              child: _KeypadButton(
                onPressed: enabled ? onBackspacePressed : null,
                child: const Icon(
                  Icons.backspace_outlined,
                  semanticLabel: AppStrings.backspace,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _KeypadButton extends StatelessWidget {
  const _KeypadButton({required this.onPressed, required this.child});

  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size.fromHeight(AppDimensions.keypadButtonHeight),
      ),
      child: child,
    );
  }
}
