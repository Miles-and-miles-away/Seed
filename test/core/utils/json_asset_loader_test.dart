import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/core/utils/json_asset_loader.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('loadJsonRootOnce shares one root and forgets a failure', () async {
    const asset = 'data/app/transport_modes.json';
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMessageHandler('flutter/assets', (_) async => null);
    await expectLater(loadJsonRootOnce(asset), throwsA(isA<FlutterError>()));

    messenger.setMockMessageHandler('flutter/assets', null);
    final root = await loadJsonRootOnce(asset);
    expect(root['modes'], isNotEmpty);
    expect(await loadJsonRootOnce(asset), same(root));
    expect(await loadJsonRoot(asset), isNot(same(root)));
  });
}
