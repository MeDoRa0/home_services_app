import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/shared_localizations.dart';
import 'auth_repository.dart';

class SignOutButton extends ConsumerWidget {
  const SignOutButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      onPressed: () => ref.read(authRepositoryProvider).signOut(),
      icon: const Icon(Icons.logout),
      tooltip: SharedLocalizations.of(context).signOut,
    );
  }
}
