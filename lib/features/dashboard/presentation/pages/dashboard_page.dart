import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/features/entries/presentation/pages/entry_form_sheet.dart';
import 'package:flutter/material.dart';

/// Dashboard placeholder that hosts the add-entry FAB.
///
/// Totals, range selection, chart, and the daily list will be added here.
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: const Center(child: Text(AppStrings.appName)),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEntryForm(context),
        tooltip: AppStrings.addEntry,
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _openEntryForm(BuildContext context) async {
    final saved = await showEntryFormSheet(context);
    if (saved != true || !context.mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text(AppStrings.entrySaved)));
  }
}
