import 'dart:math' as math;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../theme.dart';

/// Slowly moving "aurora" of glowing colour blobs with twinkling stars.
/// Painted with plain radial gradients (no blur filters) inside a
/// RepaintBoundary, so it stays smooth on mid-range phones.
class AuroraBackground extends StatefulWidget {
  final Widget? child;
  final bool stars;
  const AuroraBackground({super.key, this.child, this.stars = true});
  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 18))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    if (reduce && _c.isAnimating) _c.stop();
    return Stack(fit: StackFit.passthrough, children: [
      Positioned.fill(
        child: RepaintBoundary(
          child: CustomPaint(painter: _AuroraPainter(_c, widget.stars)),
        ),
      ),
      if (widget.child != null) widget.child!,
    ]);
  }
}

class _AuroraPainter extends CustomPainter {
  final Animation<double> t;
  final bool stars;
  _AuroraPainter(this.t, this.stars) : super(repaint: t);

  static const _blobs = [
    // color, radius factor, x center, y center, x amp, y amp, speed, phase
    (Color(0xFFFF6A3D), 0.75, 0.85, 0.10, 0.18, 0.12, 1.0, 0.0),
    (Color(0xFF8E0E1C), 0.85, 0.10, 0.95, 0.20, 0.10, 1.0, 2.1),
    (Color(0xFFE53935), 0.60, 0.45, 0.45, 0.25, 0.20, 2.0, 4.2),
    (Color(0xFFFFB347), 0.45, 0.95, 0.85, 0.12, 0.15, 1.0, 1.3),
  ];

  static final _starPts = List.generate(22, (i) {
    final r = math.Random(i * 7919);
    return (r.nextDouble(), r.nextDouble(), r.nextDouble() * 1.4 + 0.6, r.nextDouble() * math.pi * 2);
  });

  @override
  void paint(Canvas canvas, Size size) {
    final a = t.value * math.pi * 2;
    final base = size.shortestSide;
    for (final b in _blobs) {
      final cx = size.width * (b.$3 + b.$5 * math.sin(a * b.$7 + b.$8));
      final cy = size.height * (b.$4 + b.$6 * math.cos(a * b.$7 + b.$8));
      final r = base * b.$2;
      final c = Offset(cx, cy);
      final paint = Paint()
        ..shader = RadialGradient(colors: [b.$1.withValues(alpha: 0.55), b.$1.withValues(alpha: 0.0)])
            .createShader(Rect.fromCircle(center: c, radius: r));
      canvas.drawCircle(c, r, paint);
    }
    if (stars) {
      final p = Paint();
      for (final s in _starPts) {
        final tw = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(a * 3 + s.$4));
        p.color = Colors.white.withValues(alpha: 0.55 * tw);
        canvas.drawCircle(Offset(s.$1 * size.width, s.$2 * size.height), s.$3, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter old) => false;
}

/// Soft, static colour wash used behind the light screens. Painted once.
class SoftBackdrop extends StatelessWidget {
  const SoftBackdrop({super.key});
  @override
  Widget build(BuildContext context) => const RepaintBoundary(child: CustomPaint(painter: _SoftPainter(), size: Size.infinite));
}

class _SoftPainter extends CustomPainter {
  const _SoftPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Brand.bg);
    void blob(Offset c, double r, Color col, double alpha) => canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(colors: [col.withValues(alpha: alpha), col.withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: c, radius: r)));
    blob(Offset(size.width * 1.0, 0), size.width * 0.9, Brand.accent, 0.16);
    blob(Offset(0, size.height * 0.55), size.width * 0.8, const Color(0xFFFF6A3D), 0.08);
    blob(Offset(size.width, size.height), size.width * 0.8, Brand.primary, 0.10);
    // subtle dot grid
    final dot = Paint()..color = Brand.primary.withValues(alpha: 0.045);
    for (double y = 12; y < size.height; y += 22) {
      for (double x = 12; x < size.width; x += 22) {
        canvas.drawCircle(Offset(x, y), 1.1, dot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Wraps any tappable surface: shrinks a little when pressed and lifts
/// slightly on mouse hover (web / desktop). Only animates a transform,
/// which is very cheap.
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final double hoverLift;
  const Pressable({super.key, required this.child, this.onTap, this.pressedScale = 0.96, this.hoverLift = 3});
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final scale = _down ? widget.pressedScale : (_hover ? 1.015 : 1.0);
    final dy = _hover && !_down ? -widget.hoverLift : 0.0;
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTapCancel: enabled ? () => setState(() => _down = false) : null,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: Duration(milliseconds: _down ? 90 : 220),
          curve: _down ? Curves.easeOut : Curves.easeOutBack,
          transformAlignment: Alignment.center,
          transform: Matrix4.translationValues(0, dy, 0)..scaleByDouble(scale, scale, 1, 1),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Fades and slides its child in once, with an optional delay (for staggered lists).
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final int delayMs;
  final double offsetY;
  const FadeSlideIn({super.key, required this.child, this.delayMs = 0, this.offsetY = 18});
  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  late final Animation<double> _a = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delayMs), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _a,
        child: widget.child,
        builder: (_, child) => Opacity(
          opacity: _a.value,
          child: Transform.translate(offset: Offset(0, widget.offsetY * (1 - _a.value)), child: child),
        ),
      );
}

/// Number that counts up to [value] whenever it changes.
class CountUp extends StatelessWidget {
  final int value;
  final TextStyle style;
  const CountUp(this.value, {super.key, required this.style});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.toDouble()),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (_, v, __) => Text('${v.round()}', style: style),
      );
}

/// A light sweep that passes over its child every few seconds (for hero buttons).
class Shine extends StatefulWidget {
  final Widget child;
  final BorderRadius borderRadius;
  const Shine({super.key, required this.child, this.borderRadius = BorderRadius.zero});
  @override
  State<Shine> createState() => _ShineState();
}

class _ShineState extends State<Shine> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: widget.borderRadius,
        child: Stack(children: [
          widget.child,
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (_, __) {
                    // sweep during the first 35% of the cycle, then rest
                    final p = (_c.value / 0.35).clamp(0.0, 1.0);
                    if (p >= 1) return const SizedBox.shrink();
                    return FractionalTranslation(
                      translation: Offset(-1.2 + 2.4 * p, 0),
                      child: Transform.rotate(
                        angle: 0.35,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [
                              Colors.white.withValues(alpha: 0),
                              Colors.white.withValues(alpha: 0.28),
                              Colors.white.withValues(alpha: 0),
                            ], stops: const [0.3, 0.5, 0.7]),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ]),
      );
}

bool get isWebBuild => kIsWeb;
