import 'package:flutter_test/flutter_test.dart';
import 'package:typed_flavor_config/typed_flavor_config.dart';
import 'package:my_example_app/app.dart';

void main() {
  setUp(() {
    FlavorConfig.reset();
    FlavorConfig.initialize(
      FlavorConfig(
        flavor: Flavor.dev,
        app: const AppConfig(
          name: 'My App dev',
          applicationId: 'com.demoflavor.dev',
          enableLogging: true,
        ),
        api: ApiConfig(baseUrl: 'https://dev.example.com'),
        features: {'payment': true},
      ),
    );
  });

  tearDown(() {
    FlavorConfig.reset();
  });

  testWidgets('MyApp renders flavor configuration details correctly',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('My App dev'), findsOneWidget);
    expect(find.textContaining('App ID: com.demoflavor.dev'), findsOneWidget);
    expect(find.textContaining('https://dev.example.com'), findsOneWidget);
    expect(find.textContaining('Payment: true'), findsOneWidget);
  });
}
