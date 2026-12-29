import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';

/// Always empty until task C-03 lists the requests.
class RequestsScreen extends StatelessWidget {
  const RequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.tabRequests)),
      body: EmptyView(
        icon: Icons.receipt_long_outlined,
        title: context.l10n.requestsEmpty,
      ),
    );
  }
}
