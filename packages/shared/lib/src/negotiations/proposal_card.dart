import 'package:material_ui/material_ui.dart';

import '../l10n/shared_localizations.dart';
import '../theme/app_theme.dart';
import '../widgets/app_card.dart';
import 'negotiation.dart';
import 'terms_summary.dart';

/// One proposal in the history of a negotiation.
class ProposalCard extends StatelessWidget {
  const ProposalCard({
    super.key,
    required this.proposal,
    required this.otherSideName,
    this.isLatest = false,
    this.actions,
  });

  final Proposal proposal;

  /// Who wrote it when the user did not.
  final String otherSideName;

  /// Older proposals are faded, because they cannot be accepted.
  final bool isLatest;

  /// Buttons below the terms, such as accepting.
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final l10n = SharedLocalizations.of(context);
    return Opacity(
      opacity: isLatest ? 1 : 0.6,
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              proposal.isMine
                  ? l10n.proposalMine
                  : l10n.proposalFrom(otherSideName),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppSpacing.xs),
            TermsSummary(terms: proposal.terms),
            if (actions case final actions?) ...[
              const SizedBox(height: AppSpacing.md),
              actions,
            ],
          ],
        ),
      ),
    );
  }
}
