import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';
import 'request_texts.dart';

/// Throws a [DataFailure] when it is not cancelled.
typedef CancelAction = Future<void> Function(
  CustomerCancelReason reason,
  String? note,
);

/// Asks why the customer cancels a request or a booking, and then runs
/// [onCancel]. Returns whether it is cancelled.
Future<bool> showCancelSheet(
  BuildContext context, {
  required String question,
  Widget? notice,
  required CancelAction onCancel,
}) async {
  final isCancelled = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) =>
        _CancelSheet(question: question, notice: notice, onCancel: onCancel),
  );
  return isCancelled ?? false;
}

class _CancelSheet extends StatefulWidget {
  const _CancelSheet({
    required this.question,
    required this.notice,
    required this.onCancel,
  });

  final String question;

  /// What the customer should know first.
  final Widget? notice;
  final CancelAction onCancel;

  @override
  State<_CancelSheet> createState() => _CancelSheetState();
}

class _CancelSheetState extends State<_CancelSheet> {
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
      await widget.onCancel(
        reason,
        reason == CustomerCancelReason.other ? _note.text : null,
      );
    } on DataFailure catch (error) {
      failure = error;
    }
    if (!mounted) return;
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
          Text(widget.question, style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          ?widget.notice,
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
