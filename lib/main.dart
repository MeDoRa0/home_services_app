import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import 'src/l10n/customer_localizations.dart';
import 'src/profile/profile_gate.dart';
import 'src/router/app_router.dart';

Future<void> main() => runBytkTamamApp(
  config: AppConfig.fromEnvironment,
  app: const CustomerApp(config: AppConfig.fromEnvironment),
);

class CustomerApp extends ConsumerWidget {
  const CustomerApp({super.key, required this.config});

  final AppConfig config;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Above the app there is no localized context yet. The name on the home
    // screen of the phone follows the phone: strings.xml and InfoPlist.strings.
    final l10n = lookupCustomerLocalizations(ref.watch(localeProvider));
    return BytkTamamApp(
      brand: AppBrand.customer,
      title: l10n.appName,
      config: config,
      home: AuthGate(
        appName: l10n.appName,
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
