import 'package:material_ui/material_ui.dart';

import '../l10n/shared_localizations.dart';

const _starCount = 5;

/// Shows a rating from 0 to 5, rounded to the nearest half star. With
/// [onChanged] it becomes an input for a whole number from 1 to 5.
class StarRating extends StatelessWidget {
  const StarRating({super.key, required this.value, this.onChanged});

  final double value;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = SharedLocalizations.of(context);
    final color = Theme.of(context).colorScheme.secondary;
    final onChanged = this.onChanged;

    if (onChanged == null) {
      return Semantics(
        label: l10n.ratingValue(value.toStringAsFixed(1)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var star = 1; star <= _starCount; star++)
              Icon(_iconFor(star), color: color, size: 20),
          ],
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var star = 1; star <= _starCount; star++)
          Semantics(
            container: true,
            button: true,
            selected: star == value,
            label: l10n.ratingStars(star),
            child: InkResponse(
              onTap: () => onChanged(star),
              child: SizedBox.square(
                dimension: 48,
                child: Icon(_iconFor(star), color: color, size: 36),
              ),
            ),
          ),
      ],
    );
  }

  IconData _iconFor(int star) {
    final halfStars = (value * 2).round();
    if (halfStars >= star * 2) return Icons.star;
    if (halfStars == star * 2 - 1) return Icons.star_half;
    return Icons.star_border;
  }
}
