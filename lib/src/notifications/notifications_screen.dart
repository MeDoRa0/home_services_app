import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';
import '../router/app_router.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  void _open(BuildContext context, AppNotification item) {
    switch (item.type) {
      case NotificationType.requestExpiredNoOffers ||
          NotificationType.requestExpiredNoAgreement ||
          NotificationType.requestExpiredNoNewTime:
        context.push(AppRoutes.newRequest);
      case NotificationType.offerReceived ||
          NotificationType.requestNeedsNewTime:
        if (item.data case {'request_id': final String id}) {
          context.push(AppRoutes.request(id));
        }
      case NotificationType.proposalReceived ||
          NotificationType.proposalAccepted ||
          NotificationType.negotiationEnded ||
          NotificationType.messageReceived:
        if (item.data case {
          'request_id': final String requestId,
          'negotiation_id': final String id,
        }) {
          // The request is below, because the negotiation goes back to it.
          context
            ..push(AppRoutes.request(requestId))
            ..push(
              item.type == NotificationType.messageReceived
                  ? AppRoutes.chat(id)
                  : AppRoutes.negotiation(id),
            );
        }
      default:
      // The screens of bookings (C-05) come later.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.tabNotifications)),
      body: NotificationCenter(
        audience: NotificationAudience.customer,
        onOpen: (item) => _open(context, item),
      ),
    );
  }
}
