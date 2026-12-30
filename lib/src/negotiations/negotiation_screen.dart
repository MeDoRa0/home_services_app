import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../bookings/booking_providers.dart';
import '../l10n/l10n.dart';
import '../router/app_router.dart';
import '../widgets/async_view.dart';
import '../widgets/refreshable_list.dart';
import 'negotiation_providers.dart';
import 'pick_chat_photo.dart';

/// The proposals and the chat with one provider.
class NegotiationScreen extends ConsumerWidget {
  const NegotiationScreen({
    super.key,
    required this.negotiationId,
    this.startsAtChat = false,
  });

  final String negotiationId;
  final bool startsAtChat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final provider = negotiationProvider(negotiationId);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.negotiationTitle)),
      body: SafeArea(
        child: AsyncView(
          value: ref.watch(provider),
          onRetry: () => ref.invalidate(provider),
          builder: (negotiation) {
            if (negotiation.status == NegotiationStatus.ended) {
              return const NegotiationEndedView();
            }
            if (negotiation.status == NegotiationStatus.confirmed &&
                _isBookingEnded(ref, negotiation)) {
              return _Terms(negotiation: negotiation);
            }
            return DefaultTabController(
              length: 2,
              initialIndex: startsAtChat ? 1 : 0,
              child: Column(
                children: [
                  TabBar(
                    tabs: [
                      Tab(text: l10n.negotiationTerms),
                      Tab(text: l10n.negotiationChat),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _Terms(negotiation: negotiation),
                        _Chat(negotiationId: negotiationId),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// Whether the chat of a confirmed negotiation is closed. False until the
  /// booking has loaded, so the chat opens without waiting for it.
  bool _isBookingEnded(WidgetRef ref, Negotiation negotiation) {
    final id = ref.watch(requestBookingIdProvider(negotiation.requestId)).value;
    if (id == null) return false;
    return ref.watch(bookingProvider(id)).value?.isEnded ?? false;
  }
}

class NegotiationEndedView extends StatelessWidget {
  const NegotiationEndedView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return EmptyView(
      icon: Icons.handshake_outlined,
      title: l10n.negotiationEnded,
      message: l10n.negotiationEndedHint,
      actionLabel: l10n.backToRequest,
      onAction: () => context.pop(true),
    );
  }
}

/// Keeps a message that is being written while the terms are on the screen.
class _Chat extends ConsumerStatefulWidget {
  const _Chat({required this.negotiationId});

  final String negotiationId;

  @override
  ConsumerState<_Chat> createState() => _ChatState();
}

class _ChatState extends ConsumerState<_Chat>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ChatView(
      negotiationId: widget.negotiationId,
      pickImage: () => pickChatPhoto(context, ref),
    );
  }
}

class _Terms extends ConsumerStatefulWidget {
  const _Terms({required this.negotiation});

  final Negotiation negotiation;

  @override
  ConsumerState<_Terms> createState() => _TermsState();
}

enum _Step { accept, end }

class _TermsState extends ConsumerState<_Terms> {
  _Step? _running;

  /// Whether the step succeeded and the screen is still open.
  Future<bool> _run(
    _Step step,
    Future<void> Function(NegotiationRepository repository) action,
  ) async {
    setState(() => _running = step);
    final isDone = await runOrShowFailure(
      context,
      () => action(ref.read(negotiationRepositoryProvider)),
    );
    if (!mounted) return false;
    setState(() => _running = null);
    // Also after a failure: the other side may have changed the terms.
    refreshAfterStep(ref, widget.negotiation);
    return isDone;
  }

  Future<void> _accept() async {
    final Negotiation(:id, :latest) = widget.negotiation;
    final isAccepted = await _run(
      _Step.accept,
      (repository) => repository.accept(id, latest.version),
    );
    if (isAccepted) await _confirmBooking();
  }

  Future<void> _confirmBooking() async {
    final isFinished = await context.push<bool>(
      AppRoutes.confirmBooking(widget.negotiation.id),
    );
    if (isFinished == true && mounted) context.pop();
  }

  Future<void> _end() async {
    final l10n = context.l10n;
    final isSure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.negotiationEndQuestion),
        content: Text(l10n.negotiationEndHint),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.keep),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.negotiationEndConfirm),
          ),
        ],
      ),
    );
    if (isSure != true || !mounted) return;
    await _run(
      _Step.end,
      (repository) => repository.end(widget.negotiation.id),
    );
  }

  /// What the customer can do with the latest proposal.
  Widget _latestActions() {
    final l10n = context.l10n;
    final negotiation = widget.negotiation;
    if (negotiation.status == NegotiationStatus.agreed) {
      return AppButton(
        label: l10n.bookingContinue,
        onPressed: _running == null ? _confirmBooking : null,
      );
    }
    if (negotiation.latest.isMine) {
      return Text(l10n.negotiationWaiting(negotiation.providerName));
    }
    return AppButton(
      label: l10n.proposalAccept,
      isLoading: _running == _Step.accept,
      onPressed: _running == null ? _accept : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final negotiation = widget.negotiation;
    final isIdle = _running == null;
    return RefreshableList(
      onRefresh: () => ref.refresh(negotiationProvider(negotiation.id).future),
      children: [
        Text(
          negotiation.providerName,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.negotiationFee(
            formatPiasters(
              negotiation.cancellationFeePiasters,
              Localizations.localeOf(context),
            ),
          ),
        ),
        if (negotiation.status == NegotiationStatus.confirmed) ...[
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: StatusBadge(
              label: l10n.bookingConfirmed,
              tone: StatusTone.success,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        for (final proposal in negotiation.proposals.reversed)
          Padding(
            key: ValueKey(proposal.version),
            padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.md),
            child: ProposalCard(
              proposal: proposal,
              otherSideName: negotiation.providerName,
              isLatest: proposal == negotiation.latest,
              actions: negotiation.isOpen && proposal == negotiation.latest
                  ? _latestActions()
                  : null,
            ),
          ),
        if (negotiation.isOpen) ...[
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: l10n.proposeOther,
            icon: Icons.edit_outlined,
            variant: AppButtonVariant.secondary,
            onPressed: isIdle
                ? () => context.push(AppRoutes.propose(negotiation.id))
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: l10n.negotiationEnd,
            icon: Icons.close,
            variant: AppButtonVariant.secondary,
            isLoading: _running == _Step.end,
            onPressed: isIdle ? _end : null,
          ),
        ],
      ],
    );
  }
}
