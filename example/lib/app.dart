import 'package:flutter/material.dart';
import 'package:typed_flavor_config/typed_flavor_config.dart';

Future<void> bootstrap(Flavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = await JsonLoader.load('config/${flavor.name}.json');
  if (config.flavor != flavor) {
    throw StateError(
        'Flavor mismatch: expected ${flavor.name}, got ${config.flavor.name}');
  }
  FlavorConfig.initialize(config);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final config = FlavorConfig.instance;
    return MaterialApp(
      title: config.appName,
      debugShowCheckedModeBanner: false,
      home: FlavorBanner(
        child: Scaffold(
          appBar: AppBar(title: Text(config.appName)),
          body: Center(
            child: Text(
              '${config.flavor}\nApp ID: ${config.applicationId}\n${config.baseUrl}\nPayment: ${config.isFeatureEnabled("payment")}',
            ),
          ),
        ),
      ),
    );
  }
}
