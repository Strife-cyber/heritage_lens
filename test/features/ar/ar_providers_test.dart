import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heritage_lens/features/ar/application/ar_providers.dart';
import 'package:heritage_lens/features/artifacts/application/model_providers.dart';
import 'package:target_ar/target_ar.dart';

void main() {
  ProviderContainer container(String? cached) {
    final result = ProviderContainer(
      overrides: [
        arStarterProvider.overrideWithValue(() async {}),
        modelSourceProvider.overrideWith((ref, id) => cached),
      ],
    );
    addTearDown(result.dispose);
    return result;
  }

  test('AR shows the file the 3D viewer already downloaded', () async {
    final providers = container('file:///data/models/abc.glb');
    providers.listen(arSessionProvider('a'), (_, _) {});

    final model = await providers.read(arSessionProvider('a').future);

    expect(model, const ModelSource.file('/data/models/abc.glb'));
  });

  test('an artifact without a model is an asset error', () async {
    final providers = container(null);
    providers.listen(arSessionProvider('a'), (_, _) {});

    await expectLater(
      providers.read(arSessionProvider('a').future),
      throwsA(isA<AssetLoadError>()),
    );
  });
}
