import 'package:material_ui/material_ui.dart';

import '../data/data_failure.dart';
import '../l10n/shared_localizations.dart';
import '../utils/error_message.dart';

/// Runs [action], and tells the user in a snack bar if it fails. Returns
/// whether it succeeded.
Future<bool> runOrShowFailure(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
    return true;
  } on DataFailure catch (failure) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            failureMessage(SharedLocalizations.of(context), failure),
          ),
        ),
      );
    }
    return false;
  }
}
