import 'package:material_ui/material_ui.dart';

import '../l10n/shared_localizations.dart';
import 'empty_view.dart';

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return EmptyView(
      icon: Icons.error_outline,
      title: message,
      actionLabel: SharedLocalizations.of(context).retry,
      onAction: onRetry,
    );
  }
}
