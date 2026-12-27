import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/features/expense_categories/domain/entities/expense_category.dart';
import 'package:flutter/material.dart';

/// One row in the expense category management list.
class ExpenseCategoryTile extends StatelessWidget {
  const ExpenseCategoryTile({
    super.key,
    required this.category,
    required this.onRename,
    required this.onDelete,
  });

  final ExpenseCategory category;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        title: Text(category.name),
        trailing: category.isOthers
            ? const Tooltip(
                message: AppStrings.defaultCategoryTooltip,
                child: Icon(Icons.lock_outline),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: AppStrings.renameCategory,
                    onPressed: onRename,
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  IconButton(
                    tooltip: AppStrings.deleteCategory,
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
      ),
    );
  }
}
