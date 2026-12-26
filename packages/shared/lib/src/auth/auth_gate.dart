import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app_config.dart';
import 'auth_repository.dart';
import 'sign_in_screen.dart';

final _signedInChangesProvider = StreamProvider<bool>(
  (ref) => ref.watch(authRepositoryProvider).signedInChanges,
);

/// Shows [child] to a signed-in user, and the sign-in screen otherwise.
class AuthGate extends ConsumerWidget {
  const AuthGate({
    super.key,
    required this.appName,
    required this.demoAccount,
    required this.child,
  });

  final String appName;
  final DemoAccount? demoAccount;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSignedIn =
        ref.watch(_signedInChangesProvider).value ??
        ref.watch(authRepositoryProvider).isSignedIn;
    return isSignedIn
        ? child
        : SignInScreen(appName: appName, demoAccount: demoAccount);
  }
}
