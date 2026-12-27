import 'package:burrr/app/router/app_routes.dart';
import 'package:burrr/core/constants/app_dimensions.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/features/settings/presentation/bloc/theme_cubit.dart';
import 'package:burrr/features/settings/presentation/bloc/theme_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Lets the user switch between light and dark mode and open category settings.
class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.settingsTitle)),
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
