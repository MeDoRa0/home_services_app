import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';
import 'request_providers.dart';
import 'request_texts.dart';

/// Asks for a reason and cancels the open request.
Future<void> showCancelRequestSheet(
  BuildContext context,
  String requestId,
) async {
  final isCancelled = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _CancelRequestSheet(requestId: requestId),
  );
  if (isCancelled != true || !context.mounted) return;
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(context.l10n.requestCancelled)));
}

class _CancelRequestSheet extends ConsumerStatefulWidget {
  const _CancelRequestSheet({required this.requestId});

  final String requestId;

  @override
  ConsumerState<_CancelRequestSheet> createState() =>
      _CancelRequestSheetState();
}

class _CancelRequestSheetState extends ConsumerState<_CancelRequestSheet> {
  final _note = TextEditingController();
  CustomerCancelReason? _reason;
  DataFailure? _failure;
  bool _isSending = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _cancel(CustomerCancelReason reason) async {
    setState(() {
      _isSending = true;
      _failure = null;
    });
    DataFailure? failure;
    try {
      await ref
          .read(requestRepositoryProvider)
          .cancel(
            widget.requestId,
            reason,
            note: reason == CustomerCancelReason.other ? _note.text : null,
          );
    } on DataFailure catch (error) {
      failure = error;
    }
    if (!mounted) return;
    // Also after a failure: the request may have changed in the meantime.
    ref
      ..invalidate(ownRequestsProvider)
      ..invalidate(requestDetailsProvider(widget.requestId));
    if (failure == null) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _isSending = false;
      _failure = failure;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final reason = _reason;
    return SingleChildScrollView(
      padding: EdgeInsetsDirectional.only(
        start: AppSpacing.lg,
        end: AppSpacing.lg,
        // Above the keyboard, or above the system bar without one.
        bottom:
            AppSpacing.lg +
            MediaQuery.viewInsetsOf(context).bottom +
            MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.requestCancelReason, style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          RadioGroup<CustomerCancelReason>(
            groupValue: reason,
            onChanged: (value) => setState(() => _reason = value),
            child: Column(
              children: [
                for (final value in CustomerCancelReason.values)
                  RadioListTile(
                    value: value,
                    enabled: !_isSending,
                    contentPadding: EdgeInsetsDirectional.zero,
                    title: Text(cancelReasonText(l10n, value)),
                  ),
              ],
            ),
          ),
          if (reason == CustomerCancelReason.other) ...[
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              label: l10n.requestCancelNote,
              controller: _note,
              maxLines: 3,
              enabled: !_isSending,
              inputFormatters: [LengthLimitingTextInputFormatter(500)],
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          if (_failure case final failure?) ...[
            Text(
              failureMessage(SharedLocalizations.of(context), failure),
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.colorScheme.error),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          AppButton(
            label: l10n.requestCancelConfirm,
            isLoading: _isSending,
            onPressed: reason == null ? null : () => _cancel(reason),
          ),
        ],
      ),
    );
  }
}
