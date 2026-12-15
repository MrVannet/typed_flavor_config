import 'package:typed_flavor_config/typed_flavor_config.dart';
import 'app.dart';

Future<void> main() async {
  await bootstrap(Flavor.staging);
}
