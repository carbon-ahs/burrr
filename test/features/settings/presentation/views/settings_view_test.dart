import 'package:bloc_test/bloc_test.dart';
import 'package:burrr/app/router/app_routes.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:burrr/features/settings/domain/entities/app_theme_preference.dart';
import 'package:burrr/features/settings/domain/entities/default_entry_kind.dart';
import 'package:burrr/features/settings/presentation/bloc/default_entry_kind_cubit.dart';
import 'package:burrr/features/settings/presentation/bloc/default_entry_kind_state.dart';
import 'package:burrr/features/settings/presentation/bloc/theme_cubit.dart';
import 'package:burrr/features/settings/presentation/bloc/theme_state.dart';
import 'package:burrr/features/settings/presentation/views/settings_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockThemeCubit extends MockCubit<ThemeState> implements ThemeCubit {}

class _MockDefaultEntryKindCubit extends MockCubit<DefaultEntryKindState>
    implements DefaultEntryKindCubit {}

void main() {
  group(SettingsView, () {
    late _MockThemeCubit cubit;
    late _MockDefaultEntryKindCubit defaultEntryKindCubit;

    setUp(() {
      cubit = _MockThemeCubit();
      defaultEntryKindCubit = _MockDefaultEntryKindCubit();
    });

    Widget wrapView({required Widget child}) {
      return MultiBlocProvider(
        providers: [
          BlocProvider<ThemeCubit>.value(value: cubit),
          BlocProvider<DefaultEntryKindCubit>.value(
            value: defaultEntryKindCubit,
          ),
        ],
        child: child,
      );
    }

    Future<void> pumpView(
      WidgetTester tester,
      ThemeState state, {
      DefaultEntryKindState defaultKindState = const DefaultEntryKindState(
        status: DefaultEntryKindStatus.ready,
      ),
    }) async {
      when(() => cubit.state).thenReturn(state);
      when(() => defaultEntryKindCubit.state).thenReturn(defaultKindState);
      await tester.pumpWidget(
        MaterialApp(home: wrapView(child: const SettingsView())),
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

    testWidgets('shows the default entry type with expense selected', (
      tester,
    ) async {
      await pumpView(tester, const ThemeState(status: ThemeStatus.ready));

      expect(find.text(AppStrings.entryFormSection), findsOneWidget);
      expect(find.text(AppStrings.defaultEntryKindLabel), findsOneWidget);
      expect(find.text(AppStrings.defaultEntryKindSubtitle), findsOneWidget);
      final selector = tester.widget<SegmentedButton<DefaultEntryKind>>(
        find.byType(SegmentedButton<DefaultEntryKind>),
      );
      expect(selector.selected, {DefaultEntryKind.expense});
    });

    testWidgets('selecting income saves the default entry type', (
      tester,
    ) async {
      when(
        () => defaultEntryKindCubit.setDefaultKind(DefaultEntryKind.income),
      ).thenAnswer((_) async {});
      await pumpView(tester, const ThemeState(status: ThemeStatus.ready));

      await tester.tap(find.text(AppStrings.incomeLabel));
      await tester.pump();

      verify(
        () => defaultEntryKindCubit.setDefaultKind(DefaultEntryKind.income),
      ).called(1);
    });

    testWidgets('selecting expense saves the default entry type', (
      tester,
    ) async {
      when(
        () => defaultEntryKindCubit.setDefaultKind(DefaultEntryKind.expense),
      ).thenAnswer((_) async {});
      await pumpView(
        tester,
        const ThemeState(status: ThemeStatus.ready),
        defaultKindState: const DefaultEntryKindState(
          status: DefaultEntryKindStatus.ready,
          kind: DefaultEntryKind.income,
        ),
      );

      await tester.tap(find.text(AppStrings.expenseLabel));
      await tester.pump();

      verify(
        () => defaultEntryKindCubit.setDefaultKind(DefaultEntryKind.expense),
      ).called(1);
    });

    testWidgets(
      'shows the expense categories tile and navigates to category settings',
      (tester) async {
        when(
          () => cubit.state,
        ).thenReturn(const ThemeState(status: ThemeStatus.ready));
        when(() => defaultEntryKindCubit.state).thenReturn(
          const DefaultEntryKindState(status: DefaultEntryKindStatus.ready),
        );
        final router = GoRouter(
          initialLocation: AppRoutes.settings,
          routes: [
            GoRoute(
              path: AppRoutes.settings,
              builder: (context, state) =>
                  wrapView(child: const SettingsView()),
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
