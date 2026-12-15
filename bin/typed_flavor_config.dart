import 'dart:io';
import 'dart:convert';

void main(List<String> args) {
  if (args.length != 1 || args.first != 'init') {
    stdout.writeln('Usage: dart run typed_flavor_config init');
    exitCode = 64;
    return;
  }
  if (!File('pubspec.yaml').existsSync()) {
    stderr.writeln('Run from the application project root.');
    exitCode = 1;
    return;
  }

  const applicationIds = {
    'dev': 'com.demoflavor.dev',
    'staging': 'com.demoflavor.staging',
    'uat': 'com.demoflavor.uat',
    'prod': 'com.demoflavor.mobile',
  };

  Directory('config').createSync(recursive: true);
  for (final flavor in ['dev', 'staging', 'uat', 'prod']) {
    final file = File('config/$flavor.json');
    if (file.existsSync()) {
      stdout.writeln('Skipped ${file.path}');
      continue;
    }
    final json = const JsonEncoder.withIndent('  ').convert({
      'flavor': flavor,
      'appName': 'My App $flavor',
      'applicationId': applicationIds[flavor],
      'baseUrl': 'https://$flavor.example.com',
      'enableLogging': flavor == 'dev',
      'timeoutSeconds': 30,
      'features': {'payment': flavor != 'dev'},
      'variables': <String, String>{'currency': 'USD'},
    });
    file.writeAsStringSync('$json\n');
    stdout.writeln('Created ${file.path}');
  }
}
