import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';
import '../requests/arrival_window_field.dart';
import '../requests/request_providers.dart';
import '../widgets/async_view.dart';
import 'negotiation_providers.dart';

const _timeStep = Duration(minutes: 30);

/// The most that the server accepts: a million pounds.
const _maxPricePiasters = 100000000;

/// Proposes other terms, starting from the latest ones.
class ProposeScreen extends ConsumerWidget {
  const ProposeScreen({super.key, required this.negotiationId});

  final String negotiationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = negotiationProvider(negotiationId);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.proposeOther)),
      body: SafeArea(
        child: AsyncView(
          value: ref.watch(provider),
          onRetry: () => ref.invalidate(provider),
          builder: (negotiation) {
            final details = requestDetailsProvider(negotiation.requestId);
            return AsyncView(
              value: ref.watch(details),
              onRetry: () => ref.invalidate(details),
              builder: (details) => _ProposeForm(
                negotiation: negotiation,
                request: details.request,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ProposeForm extends ConsumerStatefulWidget {
  const _ProposeForm({required this.negotiation, required this.request});

  final Negotiation negotiation;
  final ServiceRequest request;

  @override
  ConsumerState<_ProposeForm> createState() => _ProposeFormState();
}

class _ProposeFormState extends ConsumerState<_ProposeForm> {
  late final Terms _latest = widget.negotiation.latest.terms;
  late final _price = TextEditingController(
    text: _pounds(_latest.pricePiasters),
  );
  late final _deposit = TextEditingController(
    text: _latest.depositPiasters == 0 ? '' : _pounds(_latest.depositPiasters),
  );
  late final List<DateTime> _times = _arrivalTimes();
  late DateTime? _arrival = _times.contains(_latest.arrivalAt)
      ? _latest.arrivalAt
      : null;
  bool _showErrors = false;
  bool _isSending = false;

  static String _pounds(int piasters) => piasters % 100 == 0
      ? '${piasters ~/ 100}'
      : (piasters / 100).toStringAsFixed(2);

  /// The times left in the customer's window, and the latest proposed one.
  List<DateTime> _arrivalTimes() {
    final now = ref.read(clockProvider)();
    final ServiceRequest(:windowStart, :windowEnd) = widget.request;
    return {
      for (
        var time = windowStart;
        time.isBefore(windowEnd);
        time = time.add(_timeStep)
      )
        time,
      if (!_latest.arrivalAt.isBefore(windowStart) &&
          _latest.arrivalAt.isBefore(windowEnd))
        _latest.arrivalAt,
    }.where((time) => time.isAfter(now)).toList()..sort();
  }

  String? _priceError(int? price) {
    final l10n = context.l10n;
    final fee = widget.negotiation.cancellationFeePiasters;
    if (price == null || price == 0 || price > _maxPricePiasters) {
      return l10n.proposePriceInvalid;
    }
    // The fee is part of the offer, and is not negotiated.
    return price < fee
        ? l10n.proposePriceBelowFee(
            formatPiasters(fee, Localizations.localeOf(context)),
          )
        : null;
  }

  String? _depositError(int? deposit, int? price) {
    if (deposit == null) return context.l10n.proposeDepositInvalid;
    return price != null && deposit > price
        ? context.l10n.proposeDepositAbovePrice
        : null;
  }

  int? get _typedDeposit =>
      _deposit.text.trim().isEmpty ? 0 : tryParsePounds(_deposit.text);

  /// An error goes away as soon as it is corrected.
  void _onTyped(String _) {
    if (_showErrors) setState(() {});
  }

  @override
  void dispose() {
    _price.dispose();
    _deposit.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final price = tryParsePounds(_price.text);
    final deposit = _typedDeposit;
    final arrival = _arrival;
    if (price == null ||
        deposit == null ||
        arrival == null ||
        _priceError(price) != null ||
        _depositError(deposit, price) != null) {
      setState(() => _showErrors = true);
      return;
    }

    setState(() => _isSending = true);
    final isSent = await runOrShowFailure(
      context,
      () => ref
          .read(negotiationRepositoryProvider)
          .propose(
            widget.negotiation.id,
            Terms(
              pricePiasters: price,
              arrivalAt: arrival,
              depositPiasters: deposit,
            ),
          ),
    );
    if (!mounted) return;
    setState(() => _isSending = false);
    refreshAfterStep(ref, widget.negotiation);
    if (isSent) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);
    final isIdle = !_isSending;
    final price = tryParsePounds(_price.text);
    const amount = TextInputType.numberWithOptions(decimal: true);

    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.lg,
        children: [
          AppTextField(
            label: l10n.proposePrice,
            controller: _price,
            enabled: isIdle,
            keyboardType: amount,
            errorText: _showErrors ? _priceError(price) : null,
            onChanged: _onTyped,
          ),
          DropdownButtonFormField<DateTime>(
            initialValue: _arrival,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: SharedLocalizations.of(context).arrivalLabel,
              helperText: formatCairoDate(widget.request.windowStart, locale),
              errorMaxLines: 3,
              errorText: _times.isEmpty
                  ? l10n.proposeNoTimes
                  : _showErrors && _arrival == null
                  ? l10n.proposeArrivalRequired
                  : null,
            ),
            items: [
              for (final time in _times)
                DropdownMenuItem(
                  value: time,
                  child: Text(formatCairoTime(time, locale)),
                ),
            ],
            onChanged: isIdle
                ? (time) => setState(() => _arrival = time)
                : null,
          ),
          AppTextField(
            label: l10n.proposeDeposit,
            controller: _deposit,
            enabled: isIdle,
            keyboardType: amount,
            errorText: _showErrors ? _depositError(_typedDeposit, price) : null,
            onChanged: _onTyped,
          ),
          AppButton(
            label: l10n.proposeSend,
            isLoading: _isSending,
            onPressed: _times.isEmpty ? null : _send,
          ),
        ],
      ),
    );
  }
}
