import 'package:material_ui/material_ui.dart';

import '../l10n/shared_localizations.dart';
import '../theme/app_theme.dart';

enum TimelineStepState { done, current, upcoming }

class TimelineStep {
  const TimelineStep({required this.title, required this.state, this.subtitle});

  final String title;
  final String? subtitle;
  final TimelineStepState state;
}

class StatusTimeline extends StatelessWidget {
  const StatusTimeline({super.key, required this.steps});

  final List<TimelineStep> steps;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (index, step) in steps.indexed)
          _TimelineRow(step: step, isLast: index == steps.length - 1),
      ],
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.step, required this.isLast});

  final TimelineStep step;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final l10n = SharedLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (icon, stateLabel) = switch (step.state) {
      TimelineStepState.done => (Icons.check_circle, l10n.stepDone),
      TimelineStepState.current => (
        Icons.radio_button_checked,
        l10n.stepCurrent,
      ),
      TimelineStepState.upcoming => (
        Icons.radio_button_unchecked,
        l10n.stepUpcoming,
      ),
    };
    final isUpcoming = step.state == TimelineStepState.upcoming;
    final isCurrent = step.state == TimelineStepState.current;

    return MergeSemantics(
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(
              children: [
                Icon(
                  icon,
                  semanticLabel: stateLabel,
                  color: isUpcoming ? colors.outline : colors.primary,
                ),
                if (!isLast)
                  Expanded(
                    child: VerticalDivider(
                      width: 2,
                      thickness: 2,
                      color: step.state == TimelineStepState.done
                          ? colors.primary
                          : colors.outlineVariant,
                    ),
                  ),
              ],
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  bottom: isLast ? 0 : AppSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.title,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: isUpcoming ? colors.onSurfaceVariant : null,
                        fontWeight: isCurrent ? FontWeight.w700 : null,
                      ),
                    ),
                    if (step.subtitle case final subtitle?)
                      Text(
                        subtitle,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
