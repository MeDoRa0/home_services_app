import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';

/// Always empty until task C-02 connects the shared notification center.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.tabNotifications)),
      body: EmptyView(
        icon: Icons.notifications_outlined,
        title: context.l10n.notificationsEmpty,
      ),
    );
  }
}
