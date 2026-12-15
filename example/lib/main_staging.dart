import 'package:flavor_config/flavor_config.dart';
import 'app.dart';

Future<void> main() async {
  await bootstrap(Flavor.staging);
}
