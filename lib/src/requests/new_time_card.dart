import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';
import 'arrival_window.dart';
import 'arrival_window_field.dart';
import 'request_providers.dart';

/// Whether the provider cancelled and the customer's window is over, so nobody
/// can make an offer before the customer chooses another one.
bool needsNewTime(ServiceRequest request, DateTime now) =>
    request.status == RequestStatus.open &&
    !request.windowEnd.isAfter(now) &&
    (request.renewalDeadline?.isAfter(now) ?? false);

class NewTimeCard extends ConsumerStatefulWidget {
  const NewTimeCard({super.key, required this.request});

  final ServiceRequest request;

  @override
  ConsumerState<NewTimeCard> createState() => _NewTimeCardState();
}

class _NewTimeCardState extends ConsumerState<NewTimeCard> {
  late ArrivalWindow _window = ArrivalWindow.next(ref.read(clockProvider)());
  bool _isWindowOver = false;
  bool _isSending = false;

  Future<void> _send() async {
    if (_window.isOver(ref.read(clockProvider)())) {
      setState(() => _isWindowOver = true);
      return;
    }
    final id = widget.request.id;
    setState(() => _isSending = true);
    final isDone = await runOrShowFailure(
      context,
      () => ref
          .read(requestRepositoryProvider)
          .reschedule(id, windowStart: _window.start, windowEnd: _window.end),
    );
    if (!mounted) return;
    setState(() => _isSending = false);
    // Also after a failure: the deadline may have passed.
    ref
      ..invalidate(ownRequestsProvider)
      ..invalidate(requestDetailsProvider(id));
    if (!isDone) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l10n.newTimeSent)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Text(l10n.newTimeTitle, style: theme.textTheme.titleMedium),
          Text(
            l10n.newTimeHint(
              formatCairoDateTime(
                widget.request.renewalDeadline!,
                Localizations.localeOf(context),
              ),
            ),
          ),
          ArrivalWindowField(
            window: _window,
            onChanged: _isSending
                ? null
                : (window) => setState(() {
                    _window = window;
                    _isWindowOver = false;
                  }),
          ),
          if (_isWindowOver)
            Text(
              l10n.requestWindowOver,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          AppButton(
            label: l10n.newTimeSend,
            isLoading: _isSending,
            onPressed: _send,
          ),
        ],
      ),
    );
  }
}
