import 'package:burrr/core/constants/app_strings.dart';
import 'package:flutter/material.dart';

/// Shared presentational dialog for adding or renaming an expense category.
///
/// It owns the text field and busy/error rendering only. Validation and
/// persistence stay in the hosting feature's bloc.
class CategoryNameDialog extends StatefulWidget {
  const CategoryNameDialog({
    super.key,
    required this.title,
    required this.confirmLabel,
    required this.onSubmit,
    required this.onCancel,
    this.initialName = '',
    this.busy = false,
    this.errorMessage,
  });

  final String title;
  final String confirmLabel;
  final String initialName;
  final bool busy;
  final String? errorMessage;
  final ValueChanged<String> onSubmit;
  final VoidCallback onCancel;

  @override
  State<CategoryNameDialog> createState() => _CategoryNameDialogState();
}

class _CategoryNameDialogState extends State<CategoryNameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!widget.busy) {
      widget.onSubmit(_controller.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final errorMessage = widget.errorMessage;
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _controller,
            enabled: !widget.busy,
            autofocus: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            decoration: const InputDecoration(
              labelText: AppStrings.categoryNameLabel,
              hintText: AppStrings.categoryNameHint,
            ),
          ),
          if (errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                errorMessage,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: widget.busy ? null : widget.onCancel,
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: widget.busy ? null : _submit,
          child: widget.busy
              ? const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
