import 'package:burrr/app/router/app_routes.dart';
import 'package:burrr/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:burrr/features/entries/presentation/pages/all_entries_page.dart';
import 'package:go_router/go_router.dart';

final GoRouter appRouter = GoRouter(
  routes: [
    GoRoute(
      path: AppRoutes.dashboard,
      builder: (context, state) => const DashboardPage(),
    ),
    GoRoute(
      path: AppRoutes.entries,
      builder: (context, state) => const AllEntriesPage(),
    ),
  ],
);
