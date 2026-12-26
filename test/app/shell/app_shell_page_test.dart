import 'package:burrr/app/shell/app_shell_page.dart';
import 'package:burrr/core/constants/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  group(AppShellPage, () {
    Future<GoRouter> pumpShell(WidgetTester tester) async {
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (context, state, navigationShell) =>
                AppShellPage(navigationShell: navigationShell),
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/',
                    builder: (context, state) =>
                        const Scaffold(body: Text('dashboard-page')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/entries',
                    builder: (context, state) =>
                        const Scaffold(body: Text('entries-page')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/settings',
                    builder: (context, state) =>
                        const Scaffold(body: Text('settings-page')),
                  ),
                ],
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      return router;
    }

    testWidgets('shows three navigation destinations and the dashboard', (
      tester,
    ) async {
      await pumpShell(tester);

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text(AppStrings.dashboardTitle), findsOneWidget);
      expect(find.text(AppStrings.navEntries), findsOneWidget);
      expect(find.text(AppStrings.navSettings), findsOneWidget);
      expect(find.text('dashboard-page'), findsOneWidget);
    });

    testWidgets('switches to entries and settings when tapped', (tester) async {
      await pumpShell(tester);

      await tester.tap(find.text(AppStrings.navEntries));
      await tester.pumpAndSettle();
      expect(find.text('entries-page'), findsOneWidget);

      await tester.tap(find.text(AppStrings.navSettings));
      await tester.pumpAndSettle();
      expect(find.text('settings-page'), findsOneWidget);

      await tester.tap(find.text(AppStrings.dashboardTitle));
      await tester.pumpAndSettle();
      expect(find.text('dashboard-page'), findsOneWidget);
    });
  });
}
