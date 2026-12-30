import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../directory/provider_reputation.dart';
import '../l10n/l10n.dart';
import '../router/app_router.dart';
import '../widgets/async_view.dart';
import 'negotiation_providers.dart';

/// There is no order by rating, so new providers have the same chance.
enum _Order { oldest, price, arrival }

/// The offers on an open request, which arrive while it is on the screen.
class OffersSection extends ConsumerStatefulWidget {
  const OffersSection({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<OffersSection> createState() => _OffersSectionState();
}

class _OffersSectionState extends ConsumerState<OffersSection> {
  _Order _order = _Order.oldest;

  /// The offer whose button was pressed, and whether it is being accepted as
  /// it is.
  ({String offerId, bool isAccepting})? _running;

  List<ReceivedOffer> _sorted(List<ReceivedOffer> offers) {
    int compare(ReceivedOffer a, ReceivedOffer b) {
      final result = switch (_order) {
        _Order.oldest => 0,
        _Order.price => a.terms.pricePiasters.compareTo(b.terms.pricePiasters),
        _Order.arrival => a.terms.arrivalAt.compareTo(b.terms.arrivalAt),
      };
      // The oldest of equal offers comes first.
      return result != 0
          ? result
          : offers.indexOf(a).compareTo(offers.indexOf(b));
    }

    return [...offers]..sort(compare);
  }

  /// Accepts the offer as it is, or only starts to negotiate it.
  Future<void> _start(ReceivedOffer offer, {required bool isAccepting}) async {
    setState(() => _running = (offerId: offer.id, isAccepting: isAccepting));
    final repository = ref.read(negotiationRepositoryProvider);
    late String id;
    final isDone = await runOrShowFailure(context, () async {
      id = await repository.start(offer.id);
      if (isAccepting) await _acceptOffer(repository, id);
    });
    if (!mounted) return;
    setState(() => _running = null);
    // Also after a failure: the offer may have changed in the meantime.
    ref.invalidate(offerBoardProvider(widget.requestId));
    if (!isDone) return;
    context.push(
      isAccepting ? AppRoutes.confirmBooking(id) : AppRoutes.negotiation(id),
    );
  }

  Future<void> _acceptOffer(NegotiationRepository repository, String id) async {
    try {
      await repository.accept(id, 1);
    } on DataFailure catch (failure) {
      // The offer cannot be accepted any more. The customer did not ask to
      // negotiate it, so the other offers are made available again.
      if (const {
        'PROVIDER_TIME_CONFLICT',
        'ARRIVAL_PASSED',
      }.contains(failure.code)) {
        try {
          await repository.end(id);
        } on DataFailure {
          // The open negotiation is shown, and can be ended there.
        }
      }
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = offerBoardProvider(widget.requestId);
    return AsyncView(
      value: ref.watch(provider),
      onRetry: () => ref.invalidate(provider),
      builder: (board) {
        final (:offers, :negotiation) = board;
        if (offers.isEmpty && negotiation == null) {
          return Text(l10n.requestOpenHint);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md,
          children: [
            if (negotiation != null) _OpenNegotiation(negotiation: negotiation),
            Text(
              l10n.offersTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (offers.length > 1)
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final order in _Order.values)
                    ChoiceChip(
                      label: Text(switch (order) {
                        _Order.oldest => l10n.offersOldest,
                        _Order.price => l10n.offersCheapest,
                        _Order.arrival => l10n.offersEarliest,
                      }),
                      selected: order == _order,
                      onSelected: (_) => setState(() => _order = order),
                    ),
                ],
              ),
            for (final offer in _sorted(offers))
              _OfferCard(
                key: ValueKey(offer.id),
                offer: offer,
                canChoose: negotiation == null,
                isEnabled: _running == null,
                isAccepting: _running == (offerId: offer.id, isAccepting: true),
                isStarting: _running == (offerId: offer.id, isAccepting: false),
                onAccept: () => _start(offer, isAccepting: true),
                onNegotiate: () => _start(offer, isAccepting: false),
              ),
          ],
        );
      },
    );
  }
}

class _OpenNegotiation extends StatelessWidget {
  const _OpenNegotiation({required this.negotiation});

  final Negotiation negotiation;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isAgreed = negotiation.status == NegotiationStatus.agreed;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          Text(
            isAgreed
                ? l10n.negotiationAgreedWith(negotiation.providerName)
                : l10n.negotiationOpenWith(negotiation.providerName),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(l10n.negotiationOpenHint),
          if (isAgreed)
            AppButton(
              label: l10n.bookingContinue,
              onPressed: () =>
                  context.push(AppRoutes.confirmBooking(negotiation.id)),
            ),
          AppButton(
            label: l10n.negotiationOpen,
            variant: isAgreed
                ? AppButtonVariant.secondary
                : AppButtonVariant.primary,
            onPressed: () =>
                context.push(AppRoutes.negotiation(negotiation.id)),
          ),
        ],
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    super.key,
    required this.offer,
    required this.canChoose,
    required this.isEnabled,
    required this.isAccepting,
    required this.isStarting,
    required this.onAccept,
    required this.onNegotiate,
  });

  final ReceivedOffer offer;

  /// False during a negotiation, which hides the buttons.
  final bool canChoose;
  final bool isEnabled;
  final bool isAccepting;
  final bool isStarting;
  final VoidCallback onAccept;
  final VoidCallback onNegotiate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          InkWell(
            onTap: () => context.push(AppRoutes.provider(offer.providerId)),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.xs,
                    children: [
                      Text(
                        offer.providerName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      ProviderReputation.ofOffer(offer),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, semanticLabel: l10n.providerTitle),
              ],
            ),
          ),
          TermsSummary(
            terms: offer.terms,
            cancellationFeePiasters: offer.cancellationFeePiasters,
          ),
          if (canChoose) ...[
            AppButton(
              label: l10n.offerAccept,
              isLoading: isAccepting,
              onPressed: isEnabled ? onAccept : null,
            ),
            AppButton(
              label: l10n.offerNegotiate,
              variant: AppButtonVariant.secondary,
              isLoading: isStarting,
              onPressed: isEnabled ? onNegotiate : null,
            ),
          ],
        ],
      ),
    );
  }
}
