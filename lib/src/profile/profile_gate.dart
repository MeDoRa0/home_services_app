import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';
import '../widgets/async_view.dart';
import 'name_form.dart';
import 'own_profile.dart';

/// Shows [child] to a customer who has a name, and asks for the name otherwise.
class ProfileGate extends ConsumerWidget {
  const ProfileGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(ownProfileProvider);
    if (profile.value != null) return child;
    return Scaffold(
      appBar: AppBar(actions: const [LanguageToggle(), SignOutButton()]),
      body: SafeArea(
        child: AsyncView(
          value: profile,
          onRetry: () => ref.invalidate(ownProfileProvider),
          builder: (_) => const _FirstNameStep(),
        ),
      ),
    );
  }
}

class _FirstNameStep extends StatelessWidget {
  const _FirstNameStep();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.all(AppSpacing.xl),
        child: Column(
          children: [
            Text(
              l10n.nameTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(l10n.namePrompt, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.xl),
            NameForm(submitLabel: l10n.nameContinue),
          ],
        ),
      ),
    );
  }
}
