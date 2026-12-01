import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:heritage_lens/core/navigation/app_routes.dart';
import 'package:material_ui/material_ui.dart';

const _logoAsset = 'assets/images/logo_black.png';
const _duration = Duration(milliseconds: 3800);
const _sampleWidth = 360;
const _logoParticles = 1400;
const _dustParticles = 320;
const _logoScale = 1.15;
const _assembleEnd = 0.6;
const _travel = 0.6;
const _fadeStart = 0.52;
const _fadeEnd = 0.72;

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  List<_Particle>? _particles;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _duration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _finish();
      });
    _prepare();
  }

  Future<void> _prepare() async {
    try {
      final points = await _loadLogoPoints();
      if (!mounted) return;
      setState(() => _particles = _buildParticles(points));
      _controller.forward();
    } catch (_) {
      _finish();
    }
  }

  void _finish() {
    if (_finished || !mounted) return;
    _finished = true;
    context.goToDiscover();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final particles = _particles;

    return Scaffold(
      backgroundColor: Colors.black,
      body: particles == null
          ? const SizedBox.expand()
          : LayoutBuilder(
              builder: (context, constraints) {
                final side = constraints.maxWidth * _logoScale;

                return AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    final progress = _controller.value;
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        Center(
                          child: OverflowBox(
                            maxWidth: side,
                            maxHeight: side,
                            child: Opacity(
                              opacity: _logoOpacity(progress),
                              child: Image.asset(_logoAsset, width: side, height: side),
                            ),
                          ),
                        ),
                        RepaintBoundary(
                          child: CustomPaint(
                            painter: _ParticlePainter(particles: particles, progress: progress),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
    );
  }
}

double _logoOpacity(double progress) =>
    Curves.easeInOut.transform(((progress - _fadeStart) / (_fadeEnd - _fadeStart)).clamp(0.0, 1.0));

Future<List<Offset>> _loadLogoPoints() async {
  final data = await rootBundle.load(_logoAsset);
  final codec = await ui.instantiateImageCodec(
    data.buffer.asUint8List(),
    targetWidth: _sampleWidth,
  );
  final image = (await codec.getNextFrame()).image;
  final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;

  final width = image.width;
  final height = image.height;
  final points = <Offset>[];

  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      if (bytes.getUint8((y * width + x) * 4) > 110) {
        points.add(Offset(x / width, y / height));
      }
    }
  }

  image.dispose();
  codec.dispose();
  return points;
}

List<_Particle> _buildParticles(List<Offset> points) {
  final random = Random(7);
  final shuffled = [...points]..shuffle(random);
  final logo = shuffled.take(_logoParticles);

  Offset anywhere() => Offset(random.nextDouble() * 1.2 - 0.1, random.nextDouble() * 1.2 - 0.1);

  return [
    for (final target in logo)
      _Particle(
        start: anywhere(),
        target:
            target +
            Offset(
              (random.nextDouble() - 0.5) / _sampleWidth,
              (random.nextDouble() - 0.5) / _sampleWidth,
            ),
        delay: random.nextDouble() * (1 - _travel),
        startSize: 3 + random.nextDouble() * 7,
        endSize: 1.8 + random.nextDouble() * 1.6,
        sway: (random.nextDouble() - 0.5) * 70,
        keep: true,
      ),
    for (var i = 0; i < _dustParticles; i++)
      _Particle(
        start: anywhere(),
        target: Offset(0.3 + random.nextDouble() * 0.4, 0.3 + random.nextDouble() * 0.4),
        delay: random.nextDouble() * (1 - _travel),
        startSize: 2 + random.nextDouble() * 6,
        endSize: 1,
        sway: (random.nextDouble() - 0.5) * 90,
        keep: false,
      ),
  ];
}

class _Particle {
  const _Particle({
    required this.start,
    required this.target,
    required this.delay,
    required this.startSize,
    required this.endSize,
    required this.sway,
    required this.keep,
  });

  final Offset start;
  final Offset target;
  final double delay;
  final double startSize;
  final double endSize;
  final double sway;
  final bool keep;
}

class _ParticlePainter extends CustomPainter {
  _ParticlePainter({required this.particles, required this.progress});

  final List<_Particle> particles;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.width * _logoScale;
    final origin = Offset((size.width - side) / 2, (size.height - side) / 2);
    final assemble = (progress / _assembleEnd).clamp(0.0, 1.0);
    final fade = 1 - _logoOpacity(progress);
    if (fade <= 0) return;

    final paint = Paint()..isAntiAlias = false;

    for (final particle in particles) {
      final t = ((assemble - particle.delay) / _travel).clamp(0.0, 1.0);
      if (t == 0) continue;

      final eased = Curves.easeInOutCubic.transform(t);
      final from = Offset(particle.start.dx * size.width, particle.start.dy * size.height);
      final to = origin + particle.target * side;
      final line = to - from;
      final length = line.distance;
      final sideways = length == 0
          ? Offset.zero
          : Offset(-line.dy, line.dx) / length * (sin(pi * eased) * particle.sway);
      final position = Offset.lerp(from, to, eased)! + sideways;

      var alpha = min(1.0, t / 0.2);
      if (!particle.keep) alpha *= 0.6 * (1 - eased);

      final dimension = ui.lerpDouble(particle.startSize, particle.endSize, eased)!;

      paint.color = Colors.white.withValues(alpha: alpha * fade);
      canvas.drawRect(
        Rect.fromCenter(center: position, width: dimension, height: dimension),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter oldDelegate) => oldDelegate.progress != progress;
}
