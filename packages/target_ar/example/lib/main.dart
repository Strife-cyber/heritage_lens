import 'package:material_ui/material_ui.dart';
import 'package:target_ar/target_ar.dart';

/// Pass your own key with `--dart-define=VUFORIA_LICENSE_KEY=...`.
const _licenseKey = String.fromEnvironment('VUFORIA_LICENSE_KEY');

void main() {
  runApp(const ExampleApp());
}

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(home: ArScreen());
  }
}

class ArScreen extends StatefulWidget {
  const ArScreen({super.key});

  @override
  State<ArScreen> createState() => _ArScreenState();
}

class _ArScreenState extends State<ArScreen> {
  final _controller = ArController();
  late final Future<void> _initialized = TargetAr.initialize(licenseKey: _licenseKey);
  String _status = 'Point the camera at the target';
  bool _torchOn = false;

  // The Stones target from Vuforia's sample database, bundled as Flutter assets (see pubspec.yaml).
  static const _targets = [
    ImageTarget.fromDatabase(
      database: ArSource.asset('assets/targets/StonesAndChips.xml'),
      name: 'stones',
    ),
  ];

  // A walking figure (Khronos's CesiumMan sample), downloaded the first time and cached.
  late final _content = {
    'stones': ArModel(
      source: ArSource.url(
        Uri.parse(
          'https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/CesiumMan/glTF-Binary/CesiumMan.glb',
        ),
      ),
      transform: ArTransform(scale: 0.05),
      animation: const ArAnimation.loop(index: 0),
    ),
  };

  void _onTargetEvent(TargetEvent event) {
    setState(() {
      _status = switch (event) {
        TargetFound(:final name) => 'Found $name',
        TargetLost(:final name) => 'Lost $name',
        TargetLimited(:final name) => '$name is only partly visible',
      };
    });
  }

  Future<void> _toggleTorch() async {
    _torchOn = !_torchOn;
    await _controller.setTorch(_torchOn);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('target_ar example')),
      body: FutureBuilder<void>(
        future: _initialized,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            final error = snapshot.error;
            return Center(child: Text(error is ArError ? error.message : '$error'));
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          return Stack(
            children: [
              ArView(
                controller: _controller,
                targets: _targets,
                content: _content,
                interactive: true,
                onTargetEvent: _onTargetEvent,
                loadingBuilder: (_) => const Center(child: CircularProgressIndicator()),
                errorBuilder: (_, error) => Center(child: Text(error.message)),
              ),
              Positioned(left: 16, right: 16, bottom: 16, child: Text(_status)),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _toggleTorch,
        child: const Icon(Icons.flashlight_on),
      ),
    );
  }
}
