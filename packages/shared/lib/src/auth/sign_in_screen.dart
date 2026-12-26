import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app_config.dart';
import '../l10n/shared_localizations.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/language_toggle.dart';
import 'auth_repository.dart';
import 'code_step.dart';
import 'phone_number.dart';

enum _Request { sendCode, verifyCode, demo }

/// Login by phone number and then the code sent to it. Both steps are one
/// route, so nothing is left to close after the user signs in.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({
    super.key,
    required this.appName,
    required this.demoAccount,
  });

  final String appName;

  /// The demo button is hidden when this is null.
  final DemoAccount? demoAccount;

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _phoneController = TextEditingController();

  /// The phone that received a code, or null in the phone step.
  String? _sentTo;
  _Request? _running;
  AuthFailureReason? _failure;
  bool _isPhoneInvalid = false;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  /// Runs one request at a time. Returns whether it succeeded.
  Future<bool> _run(
    _Request request,
    Future<void> Function(AuthRepository auth) action,
  ) async {
    if (_running != null) return false;
    setState(() {
      _running = request;
      _failure = null;
      _isPhoneInvalid = false;
    });
    AuthFailureReason? failure;
    try {
      await action(ref.read(authRepositoryProvider));
    } on AuthFailure catch (error) {
      failure = switch (error.reason) {
        // These messages are about what the user typed, or point to the demo
        // button that just failed.
        AuthFailureReason.invalidCode || AuthFailureReason.cannotReceiveCode
            when request == _Request.demo =>
          AuthFailureReason.unknown,
        final reason => reason,
      };
    }
    if (!mounted) return false;
    setState(() {
      _running = null;
      _failure = failure;
    });
    return failure == null;
  }

  Future<bool> _sendCode(String phone) =>
      _run(_Request.sendCode, (auth) => auth.sendCode(phone));

  Future<void> _submitPhone() async {
    final phone = parseEgyptianMobile(_phoneController.text);
    if (phone == null) {
      setState(() {
        _isPhoneInvalid = true;
        _failure = null;
      });
      return;
    }
    if (await _sendCode(phone)) setState(() => _sentTo = phone);
  }

  void _signInWithDemo(DemoAccount demo) => _run(_Request.demo, (auth) async {
    try {
      await auth.sendCode(demo.phone);
    } on AuthFailure catch (error) {
      // Everyone shares the demo account, so a code may have been sent less
      // than a minute ago. The server still accepts the fixed code.
      if (error.reason != AuthFailureReason.tooManyAttempts) rethrow;
    }
    if (!mounted) return;
    await auth.verifyCode(phone: demo.phone, code: demo.code);
  });

  void _changePhone() {
    if (_running != null) return;
    setState(() {
      _sentTo = null;
      _failure = null;
    });
  }

  String? _failureMessage(SharedLocalizations l10n) => switch (_failure) {
    null => null,
    AuthFailureReason.invalidCode => l10n.errorLoginCode,
    AuthFailureReason.cannotReceiveCode =>
      widget.demoAccount == null ? l10n.errorNoSms : l10n.errorNoSmsUseDemo,
    AuthFailureReason.tooManyAttempts => l10n.errorTooManyAttempts,
    AuthFailureReason.noConnection => l10n.errorNoConnection,
    AuthFailureReason.unknown => l10n.errorGeneric,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = SharedLocalizations.of(context);
    final sentTo = _sentTo;
    return PopScope(
      canPop: sentTo == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _changePhone();
      },
      child: Scaffold(
        appBar: AppBar(actions: [LanguageToggle(enabled: _running == null)]),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.all(AppSpacing.xl),
              child: sentTo == null
                  ? _buildPhoneStep(l10n)
                  : CodeStep(
                      phone: sentTo,
                      errorText: _failureMessage(l10n),
                      isVerifying: _running == _Request.verifyCode,
                      isResending: _running == _Request.sendCode,
                      onSubmit: (code) => _run(
                        _Request.verifyCode,
                        (auth) => auth.verifyCode(phone: sentTo, code: code),
                      ),
                      onResend: () => _sendCode(sentTo),
                      onChangePhone: _changePhone,
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhoneStep(SharedLocalizations l10n) {
    final theme = Theme.of(context);
    final isIdle = _running == null;
    return Column(
      children: [
        Text(
          widget.appName,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(l10n.signInPrompt, textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.xl),
        AppTextField(
          label: l10n.phoneLabel,
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          textDirection: TextDirection.ltr,
          enabled: isIdle,
          errorText: _isPhoneInvalid ? l10n.errorPhoneInvalid : null,
          onSubmitted: (_) => _submitPhone(),
        ),
        if (_failureMessage(l10n) case final message?) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: theme.colorScheme.error),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          label: l10n.sendCode,
          isLoading: _running == _Request.sendCode,
          onPressed: isIdle ? _submitPhone : null,
        ),
        if (widget.demoAccount case final demo?) ...[
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: l10n.tryDemo,
            variant: AppButtonVariant.secondary,
            isLoading: _running == _Request.demo,
            onPressed: isIdle ? () => _signInWithDemo(demo) : null,
          ),
        ],
      ],
    );
  }
}
