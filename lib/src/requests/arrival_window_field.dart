import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';
import 'arrival_window.dart';

/// The current time, which tests replace.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// How far ahead a request can be.
const _maxDaysAhead = 60;

class ArrivalWindowField extends ConsumerWidget {
  const ArrivalWindowField({
    super.key,
    required this.window,
    required this.onChanged,
  });

  final ArrivalWindow window;

  /// Null disables the field.
  final ValueChanged<ArrivalWindow>? onChanged;

  Future<void> _pickDay(BuildContext context, DateTime now) async {
    // Otherwise the typed field gets the focus back, and the page jumps to it.
    FocusScope.of(context).unfocus();
    final today = cairoDay(now);
    final day = await showDatePicker(
      context: context,
      initialDate: window.day.isBefore(today) ? today : window.day,
      firstDate: today,
      lastDate: today.add(const Duration(days: _maxDaysAhead)),
    );
    if (day == null) return;
    onChanged?.call(
      window.withDay(DateTime.utc(day.year, day.month, day.day), now),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);
    final now = ref.watch(clockProvider)();
    final onChanged = this.onChanged;
    // The chosen hour stays in the list when it passes on the open screen.
    final startHours = {
      window.startHour,
      ...ArrivalWindow.startHours(window.day, now),
    }.toList()..sort();

    Widget hours(
      String label,
      int value,
      List<int> options,
      ArrivalWindow Function(int hour) change,
    ) => Expanded(
      child: DropdownButtonFormField<int>(
        // The field reads its value only once.
        key: ValueKey((label, value, window.day)),
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final hour in options)
            DropdownMenuItem(
              value: hour,
              child: Text(
                formatCairoTime(
                  fromCairoTime(
                    window.day.year,
                    window.day.month,
                    window.day.day,
                    hour,
                  ),
                  locale,
                ),
              ),
            ),
        ],
        onChanged: onChanged == null
            ? null
            : (hour) => onChanged(change(hour!)),
      ),
    );

    return Column(
      children: [
        AppButton(
          label: formatCairoDate(window.start, locale),
          icon: Icons.calendar_today_outlined,
          variant: AppButtonVariant.secondary,
          onPressed: onChanged == null ? null : () => _pickDay(context, now),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            hours(
              l10n.windowFrom,
              window.startHour,
              startHours,
              window.withStart,
            ),
            const SizedBox(width: AppSpacing.md),
            hours(
              l10n.windowTo,
              window.endHour,
              window.endHours,
              window.withEnd,
            ),
          ],
        ),
      ],
    );
  }
}
