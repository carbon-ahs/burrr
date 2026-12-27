import 'package:bloc_test/bloc_test.dart';
import 'package:burrr/app/router/app_routes.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/features/settings/domain/entities/app_theme_preference.dart';
import 'package:burrr/features/settings/presentation/bloc/theme_cubit.dart';
import 'package:burrr/features/settings/presentation/bloc/theme_state.dart';
import 'package:burrr/features/settings/presentation/views/settings_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockThemeCubit extends MockCubit<ThemeState> implements ThemeCubit {}

void main() {
  group(SettingsView, () {
    late _MockThemeCubit cubit;

    setUp(() {
      cubit = _MockThemeCubit();
    });

    Future<void> pumpView(WidgetTester tester, ThemeState state) async {
      when(() => cubit.state).thenReturn(state);
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<ThemeCubit>.value(
            value: cubit,
            child: const SettingsView(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows the dark mode switch turned off in light mode', (
      tester,
    ) async {
      await pumpView(tester, const ThemeState(status: ThemeStatus.ready));

      expect(find.text(AppStrings.settingsTitle), findsOneWidget);
      expect(find.text(AppStrings.appearanceSection), findsOneWidget);
      expect(find.text(AppStrings.darkModeLabel), findsOneWidget);
      expect(find.text(AppStrings.darkModeSubtitle), findsOneWidget);
      final switchTile = tester.widget<SwitchListTile>(
        find.byType(SwitchListTile),
      );
      expect(switchTile.value, isFalse);
    });

    testWidgets('shows the dark mode switch turned on in dark mode', (
      tester,
    ) async {
      await pumpView(
        tester,
        const ThemeState(
          status: ThemeStatus.ready,
          preference: AppThemePreference.dark,
        ),
      );

      final switchTile = tester.widget<SwitchListTile>(
        find.byType(SwitchListTile),
      );
      expect(switchTile.value, isTrue);
    });

    testWidgets('turning the switch on requests dark mode', (tester) async {
      when(() => cubit.setDarkMode(isDark: true)).thenAnswer((_) async {});
      await pumpView(tester, const ThemeState(status: ThemeStatus.ready));

      await tester.tap(find.byType(SwitchListTile));
      await tester.pump();

      verify(() => cubit.setDarkMode(isDark: true)).called(1);
    });

    testWidgets('turning the switch off requests light mode', (tester) async {
      when(() => cubit.setDarkMode(isDark: false)).thenAnswer((_) async {});
      await pumpView(
        tester,
        const ThemeState(
          status: ThemeStatus.ready,
          preference: AppThemePreference.dark,
        ),
      );

      await tester.tap(find.byType(SwitchListTile));
      await tester.pump();

      verify(() => cubit.setDarkMode(isDark: false)).called(1);
    });

    testWidgets(
      'shows the expense categories tile and navigates to category settings',
      (tester) async {
        when(
          () => cubit.state,
        ).thenReturn(const ThemeState(status: ThemeStatus.ready));
        final router = GoRouter(
          initialLocation: AppRoutes.settings,
          routes: [
            GoRoute(
              path: AppRoutes.settings,
              builder: (context, state) => BlocProvider<ThemeCubit>.value(
                value: cubit,
                child: const SettingsView(),
              ),
            ),
            GoRoute(
              path: AppRoutes.expenseCategories,
              builder: (context, state) =>
                  const Scaffold(body: Text('expense-categories-page')),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        expect(find.text(AppStrings.expensesSection), findsOneWidget);
        expect(find.text(AppStrings.expenseCategoriesTitle), findsOneWidget);
        expect(find.text(AppStrings.expenseCategoriesSubtitle), findsOneWidget);

        await tester.tap(find.text(AppStrings.expenseCategoriesTitle));
        await tester.pumpAndSettle();

        expect(find.text('expense-categories-page'), findsOneWidget);
      },
    );
  });
}
