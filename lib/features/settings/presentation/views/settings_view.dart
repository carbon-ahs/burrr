import 'package:burrr/app/router/app_routes.dart';
import 'package:burrr/core/constants/app_dimensions.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/features/settings/domain/entities/default_entry_kind.dart';
import 'package:burrr/features/settings/presentation/bloc/default_entry_kind_cubit.dart';
import 'package:burrr/features/settings/presentation/bloc/default_entry_kind_state.dart';
import 'package:burrr/features/settings/presentation/bloc/theme_cubit.dart';
import 'package:burrr/features/settings/presentation/bloc/theme_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/widgets/burrr_app_bar.dart';

/// Lets the user switch between light and dark mode, pick the default entry
/// type, and open category settings.
class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BurrrAppBar(title: AppStrings.settingsTitle),
      body: BlocBuilder<ThemeCubit, ThemeState>(
        builder: (context, state) {
          final themeCubit = context.read<ThemeCubit>();
          return ListView(
            padding: const EdgeInsets.all(AppDimensions.spacingLG),
            children: [
              Text(
                AppStrings.appearanceSection,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppDimensions.spacingSM),
              Card(
                margin: EdgeInsets.zero,
                child: SwitchListTile(
                  secondary: Icon(
                    state.isDark
                        ? Icons.dark_mode_outlined
                        : Icons.light_mode_outlined,
                  ),
                  title: const Text(AppStrings.darkModeLabel),
                  subtitle: const Text(AppStrings.darkModeSubtitle),
                  value: state.isDark,
                  onChanged: (value) => themeCubit.setDarkMode(isDark: value),
                ),
              ),
              const SizedBox(height: AppDimensions.spacingLG),
              Text(
                AppStrings.entryFormSection,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppDimensions.spacingSM),
              const _DefaultEntryKindCard(),
              const SizedBox(height: AppDimensions.spacingLG),
              Text(
                AppStrings.expensesSection,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppDimensions.spacingSM),
              Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  leading: const Icon(Icons.category_outlined),
                  title: const Text(AppStrings.expenseCategoriesTitle),
                  subtitle: const Text(AppStrings.expenseCategoriesSubtitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.expenseCategories),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DefaultEntryKindCard extends StatelessWidget {
  const _DefaultEntryKindCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocBuilder<DefaultEntryKindCubit, DefaultEntryKindState>(
      builder: (context, state) {
        final cubit = context.read<DefaultEntryKindCubit>();
        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.spacingMD),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  AppStrings.defaultEntryKindLabel,
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: AppDimensions.spacingXS),
                Text(
                  AppStrings.defaultEntryKindSubtitle,
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: AppDimensions.spacingMD),
                SegmentedButton<DefaultEntryKind>(
                  segments: const [
                    ButtonSegment(
                      value: DefaultEntryKind.income,
                      icon: Icon(Icons.south_west),
                      label: Text(AppStrings.incomeLabel),
                    ),
                    ButtonSegment(
                      value: DefaultEntryKind.expense,
                      icon: Icon(Icons.north_east),
                      label: Text(AppStrings.expenseLabel),
                    ),
                  ],
                  selected: {state.kind},
                  onSelectionChanged: (selection) {
                    if (selection.isNotEmpty) {
                      cubit.setDefaultKind(selection.first);
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
