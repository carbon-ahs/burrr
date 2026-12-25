import 'package:burrr/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:go_router/go_router.dart';

final GoRouter appRouter = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (context, state) => const DashboardPage()),
  ],
);
