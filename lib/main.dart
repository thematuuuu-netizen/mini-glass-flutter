import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LiquidGlassWidgets.initialize();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  runApp(const MiniGlassApp());
}

class MiniGlassApp extends StatelessWidget {
  const MiniGlassApp({super.key});

  @override
  Widget build(BuildContext context) {
    return LiquidGlassWidgets.wrap(
      child: const CupertinoApp(
        debugShowCheckedModeBanner: false,
        title: 'Mini Glass',
        home: MiniGlassHome(),
      ),
    );
  }
}

class MiniGlassHome extends StatefulWidget {
  const MiniGlassHome({super.key});

  @override
  State<MiniGlassHome> createState() => _MiniGlassHomeState();
}

class _MiniGlassHomeState extends State<MiniGlassHome>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  int _selected = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = math.min(640.0, MediaQuery.sizeOf(context).width - 48);
    return GlassScaffold(
      background: _AnimatedOrangeBackground(controller: _ctrl),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.only(top: 20),
            child: SizedBox(
              width: width,
              child: GlassSegmentedControl(
                segments: const [
                  GlassSegment(label: 'SONGS'),
                  GlassSegment(label: 'PROJECT'),
                  GlassSegment(label: 'SETTINGS'),
                  GlassSegment(label: 'UPDATES'),
                ],
                selectedIndex: _selected,
                onSegmentSelected: (i) => setState(() => _selected = i),
                selectedTextStyle: const TextStyle(
                  color: Color(0xFFFFFFFF),
                  fontWeight: FontWeight.w800,
                ),
                unselectedTextStyle: const TextStyle(
                  color: Color(0xB3FFFFFF),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-screen warm-orange gradient with large soft blobs drifting slowly
/// in overlapping sine/cosine paths, so the refraction through the glass
/// above them is plainly visible.
class _AnimatedOrangeBackground extends StatelessWidget {
  const _AnimatedOrangeBackground({required this.controller});

  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final t = controller.value; // 0..1 over one 24 s loop
        final size = MediaQuery.sizeOf(context);
        return Stack(
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFBF360C),
                    Color(0xFFF4511E),
                    Color(0xFFFB8C00),
                    Color(0xFFFFA000),
                    Color(0xFFFF7043),
                  ],
                ),
              ),
            ),
            ..._blobs(size, t),
          ],
        );
      },
    );
  }

  List<Widget> _blobs(Size size, double t) {
    const twoPi = math.pi * 2;
    const specs = [
      // baseX, baseY (fractions of screen), diameter, color,
      // drift amplitude X/Y (px), frequency, phase
      _BlobSpec(0.15, 0.10, 280, 0xFFFFB347, 70, 45, 1.0, 0.0),
      _BlobSpec(0.50, 0.06, 320, 0xFFFF7043, 90, 55, 0.8, 2.0),
      _BlobSpec(0.84, 0.12, 260, 0xFFFFCA28, 65, 40, 1.2, 4.0),
      _BlobSpec(0.35, 0.68, 300, 0xFFFF8A65, 95, 60, 0.9, 1.0),
    ];
    return specs.map((s) {
      final dx = s.ampX * math.sin(twoPi * t * s.freq + s.phase);
      final dy = s.ampY * math.cos(twoPi * t * s.freq * 0.9 + s.phase);
      final cx = s.bx * size.width;
      final cy = s.by * size.height;
      return Positioned(
        left: cx - s.size / 2,
        top: cy - s.size / 2,
        width: s.size,
        height: s.size,
        child: Transform.translate(
          offset: Offset(dx, dy),
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  Color(s.color).withValues(alpha: 0.95),
                  Color(s.color).withValues(alpha: 0.55),
                  Color(s.color).withValues(alpha: 0.0),
                ],
                stops: const [0.0, 0.45, 1.0],
              ),
            ),
          ),
        ),
      );
    }).toList();
  }
}

class _BlobSpec {
  const _BlobSpec(
    this.bx,
    this.by,
    this.size,
    this.color,
    this.ampX,
    this.ampY,
    this.freq,
    this.phase,
  );

  final double bx;
  final double by;
  final double size;
  final int color;
  final double ampX;
  final double ampY;
  final double freq;
  final double phase;
}
