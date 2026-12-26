import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

void main() {
  const primaryColors = {
    AppBrand.customer: Color(0xFF0F766E),
    AppBrand.provider: Color(0xFF1E3A5F),
  };

  for (final MapEntry(key: brand, value: primary) in primaryColors.entries) {
    test('${brand.name} theme uses the exact brand colors and Cairo', () {
      final theme = buildAppTheme(brand);

      expect(theme.colorScheme.primary, primary);
      expect(theme.colorScheme.secondary, const Color(0xFFF59E0B));
      expect(
        _contrast(theme.colorScheme.onSecondary, theme.colorScheme.secondary),
        greaterThanOrEqualTo(4.5),
      );
      expect(theme.textTheme.bodyMedium?.fontFamily, 'packages/shared/Cairo');
    });
  }

  test('every status badge tone is readable', () {
    for (final tone in StatusTone.values) {
      expect(
        _contrast(tone.foreground, tone.background),
        greaterThanOrEqualTo(4.5),
        reason: tone.name,
      );
    }
  });
}

double _contrast(Color a, Color b) {
  final luminances = [a.computeLuminance(), b.computeLuminance()]..sort();
  return (luminances.last + 0.05) / (luminances.first + 0.05);
}
