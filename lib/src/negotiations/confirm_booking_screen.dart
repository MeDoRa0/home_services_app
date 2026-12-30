import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';
import '../widgets/async_view.dart';
import 'negotiation_providers.dart';
import 'negotiation_screen.dart';

/// The last look at the terms before the booking. Pops with true when the
/// customer should go back to the request.
class ConfirmBookingScreen extends ConsumerWidget {
  const ConfirmBookingScreen({super.key, required this.negotiationId});

  final String negotiationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final provider = negotiationProvider(negotiationId);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.bookingConfirmTitle)),
      body: SafeArea(
        child: AsyncView(
          value: ref.watch(provider),
          onRetry: () => ref.invalidate(provider),
          builder: (negotiation) => switch (negotiation.status) {
            NegotiationStatus.ended => const NegotiationEndedView(),
            // Such as when the answer to the confirmation was lost.
            NegotiationStatus.confirmed => EmptyView(
              icon: Icons.check_circle_outline,
              title: l10n.bookingConfirmed,
              actionLabel: l10n.backToRequest,
              onAction: () => context.pop(true),
            ),
            NegotiationStatus.active ||
            NegotiationStatus.agreed => _ConfirmForm(negotiation: negotiation),
          },
        ),
      ),
    );
  }
}

class _ConfirmForm extends ConsumerStatefulWidget {
  const _ConfirmForm({required this.negotiation});

  /// Changes when the provider proposes other terms meanwhile.
  final Negotiation negotiation;

  @override
  ConsumerState<_ConfirmForm> createState() => _ConfirmFormState();
}

class _ConfirmFormState extends ConsumerState<_ConfirmForm> {
  late final int _firstVersion;
  PaymentMethod? _method;

  /// The version for which the customer agreed to the fee. New terms need a
  /// new agreement.
  int? _agreedVersion;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _firstVersion = widget.negotiation.latest.version;
  }

  Future<void> _confirm(PaymentMethod method) async {
    final negotiation = widget.negotiation;
    final Negotiation(:id, :latest) = negotiation;
    setState(() => _isSending = true);
    DataFailure? failure;
    try {
      // The provider proposed these terms while this screen was open.
      if (negotiation.status == NegotiationStatus.active) {
        await ref
            .read(negotiationRepositoryProvider)
            .accept(id, latest.version);
      }
      await ref
          .read(bookingRepositoryProvider)
          .confirm(id, version: latest.version, paymentMethod: method);
    } on DataFailure catch (error) {
      failure = error;
    }
    if (!mounted) return;
    setState(() => _isSending = false);
    refreshAfterStep(ref, negotiation);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          failure == null
              ? context.l10n.bookingConfirmed
              : failureMessage(SharedLocalizations.of(context), failure),
        ),
      ),
    );
    // After any other failure the customer can try again here, with the new
    // terms if they changed.
    if (failure == null || failure.code == 'PROVIDER_TIME_CONFLICT') {
      context.pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final negotiation = widget.negotiation;
    final latest = negotiation.latest;
    final fee = negotiation.cancellationFeePiasters;
    final isWaiting =
        negotiation.status == NegotiationStatus.active && latest.isMine;
    final hasAgreed = fee == 0 || _agreedVersion == latest.version;
    final method = _method;
    final isIdle = !_isSending;

    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(negotiation.providerName, style: theme.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          if (latest.version != _firstVersion) ...[
            Text(
              l10n.bookingTermsChanged,
              style: TextStyle(color: theme.colorScheme.error),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          AppCard(
            child: TermsSummary(
              terms: latest.terms,
              cancellationFeePiasters: fee,
            ),
          ),
          if (latest.terms.depositPiasters > 0) ...[
            const SizedBox(height: AppSpacing.md),
            Text(l10n.bookingDepositNote),
          ],
          const SizedBox(height: AppSpacing.xl),
          Text(l10n.bookingPayment, style: theme.textTheme.titleMedium),
          RadioGroup<PaymentMethod>(
            groupValue: method,
            onChanged: (value) => setState(() => _method = value),
            child: Column(
              children: [
                for (final value in PaymentMethod.values)
                  RadioListTile(
                    value: value,
                    enabled: isIdle,
                    contentPadding: EdgeInsetsDirectional.zero,
                    title: Text(switch (value) {
                      PaymentMethod.cash => l10n.paymentCash,
                      PaymentMethod.instapay => l10n.paymentInstapay,
                    }),
                  ),
              ],
            ),
          ),
          if (fee > 0)
            CheckboxListTile(
              value: hasAgreed,
              enabled: isIdle,
              contentPadding: EdgeInsetsDirectional.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(
                l10n.bookingFeeAgreement(
                  formatPiasters(fee, Localizations.localeOf(context)),
                ),
              ),
              onChanged: (value) => setState(
                () => _agreedVersion = value == true ? latest.version : null,
              ),
            ),
          const SizedBox(height: AppSpacing.lg),
          if (isWaiting) ...[
            Text(
              l10n.negotiationWaiting(negotiation.providerName),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          AppButton(
            label: l10n.bookingConfirm,
            isLoading: _isSending,
            onPressed: method == null || !hasAgreed || isWaiting
                ? null
                : () => _confirm(method),
          ),
        ],
      ),
    );
  }
}
