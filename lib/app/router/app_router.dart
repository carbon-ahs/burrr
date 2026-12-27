import 'package:burrr/app/router/app_routes.dart';
import 'package:burrr/app/shell/app_shell_page.dart';
import 'package:burrr/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:burrr/features/entries/presentation/pages/all_entries_page.dart';
import 'package:burrr/features/expense_categories/presentation/pages/expense_categories_page.dart';
import 'package:burrr/features/settings/presentation/pages/settings_page.dart';
import 'package:go_router/go_router.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.dashboard,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          AppShellPage(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.dashboard,
              builder: (context, state) => const DashboardPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.entries,
              builder: (context, state) => const AllEntriesPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.settings,
              builder: (context, state) => const SettingsPage(),
              routes: [
                GoRoute(
                  path: AppRoutes.expenseCategoriesSegment,
                  builder: (context, state) => const ExpenseCategoriesPage(),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  ],
);
