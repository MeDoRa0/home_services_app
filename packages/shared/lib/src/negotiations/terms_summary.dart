import 'package:material_ui/material_ui.dart';

import '../l10n/shared_localizations.dart';
import '../offers/terms.dart';
import '../theme/app_theme.dart';
import '../utils/cairo_time.dart';
import '../utils/money.dart';

/// The terms of an offer or a proposal, one per line. A deposit of zero is
/// left out.
class TermsSummary extends StatelessWidget {
  const TermsSummary({
    super.key,
    required this.terms,
    this.cancellationFeePiasters,
  });

  final Terms terms;

  /// Null hides it, where the user has already seen it.
  final int? cancellationFeePiasters;

  @override
  Widget build(BuildContext context) {
    final l10n = SharedLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    return Column(
      children: [
        _Line(
          label: l10n.priceLabel,
          value: formatPiasters(terms.pricePiasters, locale),
          isImportant: true,
        ),
        _Line(
          label: l10n.arrivalLabel,
          value: formatCairoDateTime(terms.arrivalAt, locale),
        ),
        if (terms.depositPiasters > 0)
          _Line(
            label: l10n.depositLabel,
            value: formatPiasters(terms.depositPiasters, locale),
          ),
        if (cancellationFeePiasters case final fee?)
          _Line(
            label: l10n.cancellationFeeLabel,
            value: formatPiasters(fee, locale),
          ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.label,
    required this.value,
    this.isImportant = false,
  });

  final String label;
  final String value;
  final bool isImportant;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(vertical: AppSpacing.xs),
        child: Row(
          children: [
            Text(
              label,
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: isImportant ? theme.textTheme.titleMedium : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
