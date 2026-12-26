import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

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
        child: Scaffold(
          appBar: AppBar(actions: const [LanguageToggle(), SignOutButton()]),
          body: const Center(child: Text(appName)),
        ),
      ),
    );
  }
}
