import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/customer_localizations.dart';
import '../l10n/l10n.dart';

class RequestStatusBadge extends StatelessWidget {
  const RequestStatusBadge({super.key, required this.status});

  final RequestStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (label, tone) = switch (status) {
      RequestStatus.open => (l10n.requestStatusOpen, StatusTone.info),
      RequestStatus.booked => (l10n.requestStatusBooked, StatusTone.success),
      RequestStatus.completed => (
        l10n.requestStatusCompleted,
        StatusTone.neutral,
      ),
      RequestStatus.cancelled => (
        l10n.requestStatusCancelled,
        StatusTone.danger,
      ),
      RequestStatus.expired => (l10n.requestStatusExpired, StatusTone.neutral),
    };
    return StatusBadge(label: label, tone: tone);
  }
}

/// When the provider should arrive, for example `1 Mar 2026, 2:00 PM to 5:00 PM`.
String requestWindowText(BuildContext context, ServiceRequest request) {
  final locale = Localizations.localeOf(context);
  return context.l10n.requestWindowValue(
    formatCairoDate(request.windowStart, locale),
    formatCairoTime(request.windowStart, locale),
    formatCairoTime(request.windowEnd, locale),
  );
}

String cancelReasonText(
  CustomerLocalizations l10n,
  CustomerCancelReason reason,
) => switch (reason) {
  CustomerCancelReason.scheduleChanged => l10n.cancelReasonScheduleChanged,
  CustomerCancelReason.problemSolved => l10n.cancelReasonProblemSolved,
  CustomerCancelReason.foundFaster => l10n.cancelReasonFoundFaster,
  CustomerCancelReason.other => l10n.cancelReasonOther,
};
