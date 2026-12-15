import 'package:typed_flavor_config/typed_flavor_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Serves a fixed set of assets so [JsonLoader] can be tested without a bundle.
class _FakeBundle extends CachingAssetBundle {
  _FakeBundle(this.contents);

  final Map<String, String> contents;

  @override
  Future<ByteData> load(String key) async {
    final value = contents[key];
    if (value == null) {
      throw FlutterError('Asset not found: $key');
    }
    final bytes = Uint8List.fromList(value.codeUnits);
    return ByteData.view(bytes.buffer);
  }
}

Map<String, dynamic> validMap([Map<String, dynamic> overrides = const {}]) => {
      'flavor': 'dev',
      'appName': 'Map App',
      'baseUrl': 'https://dev.example.com',
      ...overrides,
    };

void main() {
  tearDown(FlavorConfig.reset);

  group('Flavor', () {
    test('predefined flavors expose the right production flag', () {
      expect(Flavor.prod.isProduction, isTrue);
      expect(Flavor.dev.isProduction, isFalse);
      expect(Flavor.staging.isProduction, isFalse);
      expect(Flavor.uat.isProduction, isFalse);
    });

    test('parse treats production aliases as production', () {
      for (final name in Flavor.productionNames) {
        expect(
          Flavor.parse(name).isProduction,
          isTrue,
          reason: '"$name" should be production',
        );
      }
    });

    test('parse accepts an explicit production flag either way', () {
      expect(Flavor.parse('live_eu', isProduction: true).isProduction, isTrue);
      expect(Flavor.parse('prod', isProduction: false).isProduction, isFalse);
    });

    test('parse rejects names that are unsafe in a path', () {
      for (final name in [
        '../dev',
        'Dev',
        '1dev',
        'dev/prod',
        '',
        'dev prod'
      ]) {
        expect(
          () => Flavor.parse(name),
          throwsArgumentError,
          reason: '"$name" should be rejected',
        );
      }
    });

    test('equality accounts for name and production flag', () {
      expect(Flavor.parse('prod'), Flavor.prod);
      expect(Flavor.parse('prod').hashCode, Flavor.prod.hashCode);
      expect(Flavor.parse('qa'), Flavor.parse('qa'));
      expect(Flavor.parse('qa', isProduction: true), isNot(Flavor.parse('qa')));
      expect(Flavor.dev, isNot(Flavor.staging));
    });

    test('toString returns the bare name', () {
      expect(Flavor.staging.toString(), 'staging');
    });
  });

  group('FlavorConfig construction', () {
    test('exposes features and variables as unmodifiable maps', () {
      final config = FlavorConfig(
        flavor: Flavor.parse('qa'),
        app: const AppConfig(name: 'QA'),
        api: ApiConfig(baseUrl: 'https://example.com'),
        features: {'payment': true},
        variables: {'region': 'US'},
      );
      expect(config.isFeatureEnabled('payment'), isTrue);
      expect(config.isFeatureEnabled('missing'), isFalse);
      expect(config.variable('region'), 'US');
      expect(config.variable('missing'), isNull);
      expect(() => config.features['payment'] = false, throwsUnsupportedError);
      expect(() => config.variables['region'] = 'EU', throwsUnsupportedError);
    });

    test('rejects a blank app name', () {
      expect(
        () => FlavorConfig(
          flavor: Flavor.dev,
          app: const AppConfig(name: '   '),
          api: ApiConfig(baseUrl: 'https://example.com'),
        ),
        throwsArgumentError,
      );
    });

    group('production safety', () {
      test('rejects HTTP', () {
        expect(
          () => FlavorConfig(
            flavor: Flavor.prod,
            app: const AppConfig(name: 'Prod'),
            api: ApiConfig(baseUrl: 'http://example.com'),
          ),
          throwsArgumentError,
        );
      });

      test('rejects enabled logging', () {
        expect(
          () => FlavorConfig(
            flavor: Flavor.prod,
            app: const AppConfig(name: 'Prod', enableLogging: true),
            api: ApiConfig(baseUrl: 'https://example.com'),
          ),
          throwsArgumentError,
        );
      });

      // Regression: a production flavor named anything other than "prod" used
      // to skip these checks entirely.
      test('applies to any flavor marked production, whatever its name', () {
        for (final name in ['production', 'release', 'live']) {
          expect(
            () => FlavorConfig(
              flavor: Flavor.parse(name),
              app: const AppConfig(name: 'Prod'),
              api: ApiConfig(baseUrl: 'http://insecure.example.com'),
            ),
            throwsArgumentError,
            reason: 'flavor "$name" should enforce HTTPS',
          );
        }
        expect(
          () => FlavorConfig(
            flavor: Flavor.parse('custom_live', isProduction: true),
            app: const AppConfig(name: 'Prod', enableLogging: true),
            api: ApiConfig(baseUrl: 'https://example.com'),
          ),
          throwsArgumentError,
        );
      });

      test('does not apply to non-production flavors', () {
        final config = FlavorConfig(
          flavor: Flavor.dev,
          app: const AppConfig(name: 'Dev', enableLogging: true),
          api: ApiConfig(baseUrl: 'http://localhost:8080'),
        );
        expect(config.isProduction, isFalse);
      });
    });
  });

  group('FlavorConfig singleton', () {
    test('initialize, instance, isInitialized and reset', () {
      final config = FlavorConfig(
        flavor: Flavor.dev,
        app: const AppConfig(name: 'Dev'),
        api: ApiConfig(baseUrl: 'https://example.com'),
      );
      expect(FlavorConfig.isInitialized, isFalse);
      expect(() => FlavorConfig.instance, throwsStateError);

      FlavorConfig.initialize(config);
      expect(FlavorConfig.isInitialized, isTrue);
      expect(FlavorConfig.instance, same(config));

      expect(() => FlavorConfig.initialize(config), throwsStateError);

      FlavorConfig.reset();
      expect(FlavorConfig.isInitialized, isFalse);
      expect(() => FlavorConfig.instance, throwsStateError);
    });

    test('allowOverride replaces the published configuration', () {
      FlavorConfig.initialize(
        FlavorConfig(
          flavor: Flavor.dev,
          app: const AppConfig(name: 'Dev 1'),
          api: ApiConfig(baseUrl: 'https://example.com'),
        ),
      );
      FlavorConfig.initialize(
        FlavorConfig(
          flavor: Flavor.dev,
          app: const AppConfig(name: 'Dev 2'),
          api: ApiConfig(baseUrl: 'https://example.com'),
        ),
        allowOverride: true,
      );
      expect(FlavorConfig.instance.appName, 'Dev 2');
    });
  });

  group('FlavorConfig.fromMap', () {
    test('parses a full map', () {
      final config = FlavorConfig.fromMap({
        'flavor': 'dev',
        'appName': 'Map App',
        'applicationId': 'com.demoflavor.dev',
        'baseUrl': 'https://dev.example.com/',
        'enableLogging': true,
        'timeoutSeconds': 45.0, // numbers are narrowed to int
        'features': {'payment': true, 'beta': false},
        'variables': {'env': 'development', 'retries': 3, 'debug': false},
      });
      expect(config.flavor, Flavor.dev);
      expect(config.appName, 'Map App');
      expect(config.applicationId, 'com.demoflavor.dev');
      expect(config.baseUrl, 'https://dev.example.com');
      expect(config.api.timeout, const Duration(seconds: 45));
      expect(config.isFeatureEnabled('payment'), isTrue);
      expect(config.isFeatureEnabled('beta'), isFalse);
      expect(config.variable('env'), 'development');
      expect(config.variable('retries'), '3');
      expect(config.variable('debug'), 'false');
    });

    test('defaults the optional keys', () {
      final config = FlavorConfig.fromMap(validMap());
      expect(config.applicationId, isNull);
      expect(config.enableLogging, isFalse);
      expect(config.api.timeout, const Duration(seconds: 30));
      expect(config.features, isEmpty);
      expect(config.variables, isEmpty);
    });

    test('trims the app name', () {
      expect(
        FlavorConfig.fromMap(validMap({'appName': '  Padded  '})).appName,
        'Padded',
      );
    });

    test('honours an explicit isProduction key', () {
      expect(
        FlavorConfig.fromMap(
          validMap(
              {'flavor': 'qa', 'isProduction': true, 'enableLogging': false}),
        ).isProduction,
        isTrue,
      );
    });

    test('throws on missing required keys', () {
      expect(() => FlavorConfig.fromMap({}), throwsArgumentError);
      expect(
          () => FlavorConfig.fromMap({'flavor': 'dev'}), throwsArgumentError);
      expect(
        () => FlavorConfig.fromMap({'flavor': 'dev', 'appName': 'App'}),
        throwsArgumentError,
      );
    });

    test('throws on blank required keys', () {
      for (final key in ['flavor', 'appName', 'baseUrl']) {
        expect(
          () => FlavorConfig.fromMap(validMap({key: '  '})),
          throwsArgumentError,
          reason: 'blank "$key" should be rejected',
        );
      }
    });

    // Regression: these used to be dropped, defaulted or reported as a raw
    // TypeError instead of a named ArgumentError.
    test('throws ArgumentError on a wrongly typed value', () {
      final badValues = <String, Object>{
        'flavor': 42,
        'appName': 42,
        'baseUrl': 42,
        'applicationId': 42,
        'enableLogging': 'true',
        'isProduction': 'true',
        'timeoutSeconds': '45',
        'features': 'payment',
        'variables': 'currency',
      };
      badValues.forEach((key, value) {
        expect(
          () => FlavorConfig.fromMap(validMap({key: value})),
          throwsArgumentError,
          reason: '"$key": $value should be rejected',
        );
      });
    });

    test('throws on a non-boolean feature flag instead of disabling it', () {
      expect(
        () => FlavorConfig.fromMap(
          validMap({
            'features': {'payment': 'true'},
          }),
        ),
        throwsArgumentError,
      );
      expect(
        () => FlavorConfig.fromMap(
          validMap({
            'features': {'payment': 1},
          }),
        ),
        throwsArgumentError,
      );
    });

    test('throws on a structured variable value', () {
      expect(
        () => FlavorConfig.fromMap(
          validMap({
            'variables': {
              'nested': {'a': 'b'},
            },
          }),
        ),
        throwsArgumentError,
      );
      expect(
        () => FlavorConfig.fromMap(
          validMap({
            'variables': {
              'list': [1, 2],
            },
          }),
        ),
        throwsArgumentError,
      );
    });
  });

  group('ApiConfig', () {
    test('normalizes trailing slashes but keeps path and port', () {
      expect(
        ApiConfig(baseUrl: 'https://api.example.com///').baseUrl.toString(),
        'https://api.example.com',
      );
      expect(
        ApiConfig(baseUrl: '  https://api.example.com:8443/v1/  ')
            .baseUrl
            .toString(),
        'https://api.example.com:8443/v1',
      );
    });

    test('rejects malformed URLs', () {
      for (final url in [
        'invalid-url',
        'ftp://example.com',
        'https://',
        'https://user:pw@example.com',
        'https://example.com?a=b',
        'https://example.com#frag',
      ]) {
        expect(
          () => ApiConfig(baseUrl: url),
          throwsArgumentError,
          reason: '"$url" should be rejected',
        );
      }
    });

    test('rejects a non-positive timeout', () {
      expect(
        () => ApiConfig(baseUrl: 'https://example.com', timeout: Duration.zero),
        throwsArgumentError,
      );
      expect(
        () => ApiConfig(
          baseUrl: 'https://example.com',
          timeout: const Duration(seconds: -1),
        ),
        throwsArgumentError,
      );
    });
  });

  group('JsonLoader', () {
    test('loads and validates a config asset', () async {
      final bundle = _FakeBundle({
        'config/dev.json': '''
        {
          "flavor": "dev",
          "appName": "Bundled",
          "baseUrl": "https://dev.example.com",
          "features": {"payment": true}
        }
        ''',
      });
      final config = await JsonLoader.load('config/dev.json', bundle: bundle);
      expect(config.appName, 'Bundled');
      expect(config.isFeatureEnabled('payment'), isTrue);
    });

    test('names the asset when it is missing', () async {
      await expectLater(
        JsonLoader.load('config/missing.json', bundle: _FakeBundle(const {})),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('config/missing.json'),
          ),
        ),
      );
    });

    test('names the asset when the JSON is malformed', () async {
      await expectLater(
        JsonLoader.load(
          'config/bad.json',
          bundle: _FakeBundle({'config/bad.json': '{not json'}),
        ),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('config/bad.json'),
          ),
        ),
      );
    });

    test('rejects a non-object top level', () async {
      await expectLater(
        JsonLoader.load(
          'config/list.json',
          bundle: _FakeBundle({'config/list.json': '[1, 2, 3]'}),
        ),
        throwsArgumentError,
      );
    });

    test('names the asset when a value is invalid', () async {
      await expectLater(
        JsonLoader.load(
          'config/dev.json',
          bundle: _FakeBundle({
            'config/dev.json':
                '{"flavor":"dev","appName":"A","baseUrl":"https://a.com",'
                    '"features":{"payment":"true"}}',
          }),
        ),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message.toString(),
            'message',
            contains('config/dev.json'),
          ),
        ),
      );
    });
  });

  group('DartDefineLoader', () {
    test('throws StateError when FLAVOR is missing', () {
      expect(DartDefineLoader.load, throwsStateError);
    });
  });

  group('FlavorBanner', () {
    // debugShowCheckedModeBanner is itself a Banner, so it is turned off to
    // keep find.byType(Banner) unambiguous.
    Widget wrap(Widget child) => MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(body: Center(child: child)),
        );

    FlavorConfig configFor(Flavor flavor) => FlavorConfig(
          flavor: flavor,
          app: const AppConfig(name: 'Banner'),
          api: ApiConfig(baseUrl: 'https://example.com'),
        );

    testWidgets('shows the flavor name for a non-production flavor', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          FlavorBanner(
            config: configFor(Flavor.staging),
            child: const Text('content'),
          ),
        ),
      );
      expect(find.text('content'), findsOneWidget);
      final banner = tester.widget<Banner>(find.byType(Banner));
      expect(banner.message, 'STAGING');
      expect(banner.location, BannerLocation.topEnd);
    });

    testWidgets('renders nothing extra in production', (tester) async {
      await tester.pumpWidget(
        wrap(
          FlavorBanner(
            config: configFor(Flavor.prod),
            child: const Text('content'),
          ),
        ),
      );
      expect(find.text('content'), findsOneWidget);
      expect(find.byType(Banner), findsNothing);
    });

    testWidgets('falls back to the published configuration', (tester) async {
      FlavorConfig.initialize(configFor(Flavor.dev));
      await tester.pumpWidget(wrap(const FlavorBanner(child: Text('content'))));
      expect(tester.widget<Banner>(find.byType(Banner)).message, 'DEV');
    });

    testWidgets('degrades to the child when nothing is initialized', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(const FlavorBanner(child: Text('content'))));
      expect(find.text('content'), findsOneWidget);
      expect(find.byType(Banner), findsNothing);
    });

    testWidgets('honours a custom colour and location', (tester) async {
      await tester.pumpWidget(
        wrap(
          FlavorBanner(
            config: configFor(Flavor.uat),
            color: Colors.purple,
            location: BannerLocation.bottomStart,
            child: const Text('content'),
          ),
        ),
      );
      final banner = tester.widget<Banner>(find.byType(Banner));
      expect(banner.color, Colors.purple);
      expect(banner.location, BannerLocation.bottomStart);
    });
  });
}
