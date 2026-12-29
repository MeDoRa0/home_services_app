import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';
import '../profile/name_form.dart';
import '../profile/own_profile.dart';

class EditNameScreen extends ConsumerWidget {
  const EditNameScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.nameEditTitle)),
      body: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
        child: NameForm(
          submitLabel: l10n.nameSave,
          initialName: ref.read(ownProfileProvider).value?.fullName ?? '',
          onSaved: () => context.pop(),
        ),
      ),
    );
  }
}
