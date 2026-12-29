import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';

/// Holds the place of the request form, which is task C-02.
class NewRequestScreen extends StatelessWidget {
  const NewRequestScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.newRequestTitle)),
      body: EmptyView(
        icon: Icons.construction,
        title: context.l10n.newRequestSoon,
      ),
    );
  }
}
