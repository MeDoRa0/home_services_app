import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../account/account_screen.dart';
import '../account/edit_name_screen.dart';
import '../home/home_screen.dart';
import '../notifications/notifications_screen.dart';
import '../requests/new_request_screen.dart';
import '../requests/requests_screen.dart';
import 'app_shell.dart';

abstract final class AppRoutes {
  static const home = '/';
  static const requests = '/requests';
  static const notifications = '/notifications';
  static const account = '/account';

  // Outside the shell, so these cover the tabs.
  static const newRequest = '/new-request';
  static const editName = '/edit-name';
}

/// Lives as long as one signed-in session, so every login starts at home.
final appRouterProvider = Provider.autoDispose<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (_, _) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.requests,
                builder: (_, _) => const RequestsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.notifications,
                builder: (_, _) => const NotificationsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.account,
                builder: (_, _) => const AccountScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.newRequest,
        builder: (_, _) => const NewRequestScreen(),
      ),
      GoRoute(
        path: AppRoutes.editName,
        builder: (_, _) => const EditNameScreen(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
