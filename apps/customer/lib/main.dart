import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

const appName = 'بيتك تمام';

void main() {
  runApp(
    const ProviderScope(child: CustomerApp(config: AppConfig.fromEnvironment)),
  );
}

class CustomerApp extends StatelessWidget {
  const CustomerApp({super.key, required this.config});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    return BytkTamamApp(
      title: appName,
      config: config,
      home: const Scaffold(body: Center(child: Text(appName))),
    );
  }
}
