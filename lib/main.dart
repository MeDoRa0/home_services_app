import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import 'src/profile/profile_gate.dart';
import 'src/router/app_router.dart';

const appName = 'بيتك تمام';

Future<void> main() => runBytkTamamApp(
  config: AppConfig.fromEnvironment,
  app: const CustomerApp(config: AppConfig.fromEnvironment),
);

class CustomerApp extends StatelessWidget {
  const CustomerApp({super.key, required this.config});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    return BytkTamamApp(
      brand: AppBrand.customer,
      title: appName,
      config: config,
      home: AuthGate(
        appName: appName,
        demoAccount: config.demoCustomer,
        child: const ProfileGate(child: _SignedInApp()),
      ),
    );
  }
}

/// The router sits below the gates, so no route opens before login.
class _SignedInApp extends ConsumerWidget {
  const _SignedInApp();

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      Router.withConfig(config: ref.watch(appRouterProvider));
}
