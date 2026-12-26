import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

enum StatusTone {
  neutral(Color(0xFF374151), Color(0xFFF3F4F6)),
  info(Color(0xFF1E40AF), Color(0xFFDBEAFE)),
  success(Color(0xFF166534), Color(0xFFDCFCE7)),
  warning(Color(0xFF92400E), Color(0xFFFEF3C7)),
  danger(Color(0xFF991B1B), Color(0xFFFEE2E2));

  const StatusTone(this.foreground, this.background);

  final Color foreground;
  final Color background;
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.label, required this.tone});

  final String label;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: tone.background,
        shape: const StadiumBorder(),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: tone.foreground, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
