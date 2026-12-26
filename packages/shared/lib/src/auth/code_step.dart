import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/shared_localizations.dart';
import '../theme/app_theme.dart';
import '../utils/digits.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';

const _codeLength = 6;
const _resendDelaySeconds = 60;

/// Second step of the sign-in screen: entering the code sent to [phone].
class CodeStep extends StatefulWidget {
  const CodeStep({
    super.key,
    required this.phone,
    required this.errorText,
    required this.isVerifying,
    required this.isResending,
    required this.onSubmit,
    required this.onResend,
    required this.onChangePhone,
  });

  final String phone;
  final String? errorText;
  final bool isVerifying;
  final bool isResending;
  final ValueChanged<String> onSubmit;

  /// Returns whether a new code was sent.
  final Future<bool> Function() onResend;
  final VoidCallback onChangePhone;

  @override
  State<CodeStep> createState() => _CodeStepState();
}

class _CodeStepState extends State<CodeStep> {
  final _codeController = TextEditingController();
  Timer? _timer;
  int _secondsLeft = 0;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _secondsLeft = _resendDelaySeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _secondsLeft--);
      if (_secondsLeft == 0) timer.cancel();
    });
  }

  void _onCodeChanged(String code) {
    // Rebuilds the confirm button, which needs a complete code.
    setState(() {});
    if (code.length == _codeLength) widget.onSubmit(code);
  }

  Future<void> _resend() async {
    final wasSent = await widget.onResend();
    if (!wasSent || !mounted) return;
    setState(() {
      _codeController.clear();
      _startCountdown();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = SharedLocalizations.of(context);
    final isIdle = !widget.isVerifying && !widget.isResending;
    final code = _codeController.text;
    return Column(
      children: [
        Text(l10n.codeSentTo, textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.xs),
        Text(
          widget.phone,
          textDirection: TextDirection.ltr,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.xl),
        AppTextField(
          label: l10n.codeLabel,
          controller: _codeController,
          keyboardType: TextInputType.number,
          textDirection: TextDirection.ltr,
          autofocus: true,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [
            TextInputFormatter.withFunction(
              (_, value) => value.copyWith(text: toLatinDigits(value.text)),
            ),
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(_codeLength),
          ],
          enabled: isIdle,
          errorText: widget.errorText,
          onChanged: _onCodeChanged,
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          label: l10n.confirmCode,
          isLoading: widget.isVerifying,
          onPressed: isIdle && code.length == _codeLength
              ? () => widget.onSubmit(code)
              : null,
        ),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: _secondsLeft == 0
              ? l10n.resendCode
              : l10n.resendCodeIn(_formatSeconds(_secondsLeft)),
          variant: AppButtonVariant.secondary,
          isLoading: widget.isResending,
          onPressed: isIdle && _secondsLeft == 0 ? _resend : null,
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton(
          onPressed: isIdle ? widget.onChangePhone : null,
          child: Text(l10n.changePhone),
        ),
      ],
    );
  }
}

/// For example `0:45`.
String _formatSeconds(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
