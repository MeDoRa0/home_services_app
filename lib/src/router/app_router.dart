import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';

import '../account/account_screen.dart';
import '../account/edit_name_screen.dart';
import '../addresses/address_form_screen.dart';
import '../addresses/addresses_screen.dart';
import '../bookings/arrival_code_screen.dart';
import '../bookings/booking_screen.dart';
import '../directory/directory_screen.dart';
import '../directory/provider_screen.dart';
import '../home/home_screen.dart';
import '../maps/map_pin_screen.dart';
import '../negotiations/confirm_booking_screen.dart';
import '../negotiations/negotiation_screen.dart';
import '../negotiations/propose_screen.dart';
import '../notifications/notifications_screen.dart';
import '../requests/new_request_screen.dart';
import '../requests/request_screen.dart';
import '../requests/requests_screen.dart';
import '../reviews/review_screen.dart';
import 'app_shell.dart';

abstract final class AppRoutes {
  static const home = '/';
  static const requests = '/requests';
  static const notifications = '/notifications';
  static const account = '/account';

  // Outside the shell, so these cover the tabs.
  static const newRequest = '/new-request';
  static const directory = '/providers';
  static const editName = '/edit-name';
  static const addresses = '/addresses';

  /// Changes the `SavedAddress` in `extra`, or adds one without it.
  static const addressForm = '/address-form';

  /// Starts at the `MapPin` in `extra`, and returns the chosen one.
  static const mapPin = '/map-pin';

  static String newRequestIn(String categoryId) => Uri(
    path: newRequest,
    queryParameters: {'category': categoryId},
  ).toString();

  static String request(String id) => '/request/$id';

  static String provider(String id) => '/provider/$id';

  static String negotiation(String id) => '/negotiation/$id';

  /// The negotiation, starting at its chat.
  static String chat(String negotiationId) =>
      '/negotiation/$negotiationId?tab=chat';

  static String propose(String negotiationId) =>
      '/negotiation/$negotiationId/propose';

  static String confirmBooking(String negotiationId) =>
      '/negotiation/$negotiationId/confirm';

  static String booking(String id) => '/booking/$id';

  static String arrivalCode(String bookingId) => '/booking/$bookingId/code';

  static String review(String bookingId) => '/booking/$bookingId/review';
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
        builder: (_, state) =>
            NewRequestScreen(categoryId: state.uri.queryParameters['category']),
      ),
      GoRoute(
        path: AppRoutes.request(':id'),
        builder: (_, state) =>
            RequestScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.directory,
        builder: (_, _) => const DirectoryScreen(),
      ),
      GoRoute(
        path: AppRoutes.provider(':id'),
        builder: (_, state) =>
            ProviderScreen(providerId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.negotiation(':id'),
        builder: (_, state) => NegotiationScreen(
          negotiationId: state.pathParameters['id']!,
          startsAtChat: state.uri.queryParameters['tab'] == 'chat',
        ),
      ),
      GoRoute(
        path: AppRoutes.propose(':id'),
        builder: (_, state) =>
            ProposeScreen(negotiationId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.confirmBooking(':id'),
        builder: (_, state) =>
            ConfirmBookingScreen(negotiationId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.booking(':id'),
        builder: (_, state) =>
            BookingScreen(bookingId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.arrivalCode(':id'),
        builder: (_, state) =>
            ArrivalCodeScreen(bookingId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.review(':id'),
        builder: (_, state) =>
            ReviewScreen(bookingId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.editName,
        builder: (_, _) => const EditNameScreen(),
      ),
      GoRoute(
        path: AppRoutes.addresses,
        builder: (_, _) => const AddressesScreen(),
      ),
      GoRoute(
        path: AppRoutes.addressForm,
        builder: (_, state) =>
            AddressFormScreen(saved: state.extra as SavedAddress?),
      ),
      GoRoute(
        path: AppRoutes.mapPin,
        builder: (_, state) => MapPinScreen(initialPin: state.extra as MapPin?),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
