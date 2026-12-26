import 'package:material_ui/material_ui.dart';

import '../l10n/shared_localizations.dart';
import '../theme/app_theme.dart';

enum AppButtonVariant { primary, secondary }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.fullWidth = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool isLoading;

  /// Set to false inside a row or a centered message.
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final onPressed = isLoading ? null : this.onPressed;
    final leading = _leading(context);
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (leading != null) ...[leading, const SizedBox(width: AppSpacing.sm)],
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );
    final button = switch (variant) {
      AppButtonVariant.primary => FilledButton(
        onPressed: onPressed,
        child: content,
      ),
      AppButtonVariant.secondary => OutlinedButton(
        onPressed: onPressed,
        child: content,
      ),
    };
    return fullWidth ? SizedBox(width: double.infinity, child: button) : button;
  }

  Widget? _leading(BuildContext context) {
    if (isLoading) {
      return SizedBox.square(
        dimension: 18,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          semanticsLabel: SharedLocalizations.of(context).loading,
        ),
      );
    }
    return icon == null ? null : Icon(icon, size: 20);
  }
}
