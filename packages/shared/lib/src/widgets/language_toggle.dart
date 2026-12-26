import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/locale_controller.dart';
import '../l10n/shared_localizations.dart';

class LanguageToggle extends ConsumerWidget {
  const LanguageToggle({super.key, this.enabled = true});

  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return TextButton.icon(
      onPressed: enabled
          ? () => ref.read(localeProvider.notifier).toggle()
          : null,
      icon: const Icon(Icons.language),
      label: Text(SharedLocalizations.of(context).otherLanguageName),
    );
  }
}
