import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Hand-drawn-style vector illustrations for Copei Coffee, painted directly
/// with [CustomPainter] rather than shipped as image assets — this repo has
/// no photography/artwork checked in, so the "illustrations and icons" the
/// brand needs are built as original, theme-colored vector marks that scale
/// crisply at any size and always match the current palette exactly.

/// A stylized coffee cup + saucer, flat-illustration style. Used as the
/// brand mark (in a circle badge via [CopeiMark]) and standalone in empty
/// states / hero art.
class CoffeeCupPainter extends CustomPainter {
  const CoffeeCupPainter({
    required this.cupColor,
    required this.liquidColor,
    this.saucerColor,
  });

  final Color cupColor;
  final Color liquidColor;
  final Color? saucerColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final saucerPaint = Paint()..color = saucerColor ?? cupColor.withValues(alpha: 0.35);
    final cupPaint = Paint()..color = cupColor;
    final liquidPaint = Paint()..color = liquidColor;

    // Saucer
    canvas.drawOval(
      Rect.fromLTWH(w * 0.04, h * 0.82, w * 0.92, h * 0.11),
      saucerPaint,
    );

    // Cup body (trapezoid-ish via path)
    final cupPath = Path()
      ..moveTo(w * 0.16, h * 0.32)
      ..lineTo(w * 0.80, h * 0.32)
      ..lineTo(w * 0.72, h * 0.80)
      ..quadraticBezierTo(w * 0.70, h * 0.88, w * 0.60, h * 0.88)
      ..lineTo(w * 0.36, h * 0.88)
      ..quadraticBezierTo(w * 0.26, h * 0.88, w * 0.24, h * 0.80)
      ..close();
    canvas.drawPath(cupPath, cupPaint);

    // Liquid at the rim
    final liquidPath = Path()
      ..moveTo(w * 0.18, h * 0.34)
      ..lineTo(w * 0.78, h * 0.34)
      ..lineTo(w * 0.75, h * 0.44)
      ..lineTo(w * 0.21, h * 0.44)
      ..close();
    canvas.drawPath(liquidPath, liquidPaint);

    // Handle
    final handlePaint = Paint()
      ..color = cupColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.09
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromLTWH(w * 0.68, h * 0.40, w * 0.28, h * 0.30),
      -math.pi / 2.4,
      math.pi * 1.5,
      false,
      handlePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CoffeeCupPainter oldDelegate) {
    return oldDelegate.cupColor != cupColor ||
        oldDelegate.liquidColor != liquidColor ||
        oldDelegate.saucerColor != saucerColor;
  }
}

/// Two gently swaying steam wisps rising from a cup — animates continuously
/// via an implicit-friendly [AnimationController] driven by the widget
/// itself, so callers just drop it in like a static icon.
class AnimatedSteam extends StatefulWidget {
  const AnimatedSteam({super.key, this.color = AppColors.creamLight, this.size = 40});

  final Color color;
  final double size;

  @override
  State<AnimatedSteam> createState() => _AnimatedSteamState();
}

class _AnimatedSteamState extends State<AnimatedSteam>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          painter: _SteamPainter(color: widget.color, t: _controller.value),
        ),
      ),
    );
  }
}

class _SteamPainter extends CustomPainter {
  _SteamPainter({required this.color, required this.t});

  final Color color;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.09
      ..strokeCap = StrokeCap.round;

    void wisp(double xFrac, double phase) {
      final path = Path();
      final baseX = size.width * xFrac;
      final wobble = math.sin((t * 2 * math.pi) + phase) * size.width * 0.12;
      final lift = (t + phase / (2 * math.pi)) % 1.0;
      path.moveTo(baseX, size.height * (1 - lift * 0.15));
      path.cubicTo(
        baseX + wobble,
        size.height * 0.65,
        baseX - wobble,
        size.height * 0.35,
        baseX + wobble * 0.4,
        size.height * (0.05 + (1 - lift) * 0.1),
      );
      final fade = (math.sin(lift * math.pi)).clamp(0.0, 1.0);
      canvas.drawPath(path, paint..color = color.withValues(alpha: 0.75 * fade));
    }

    wisp(0.35, 0);
    wisp(0.65, math.pi * 0.7);
  }

  @override
  bool shouldRepaint(covariant _SteamPainter oldDelegate) => oldDelegate.t != t;
}

/// The Copei Coffee brand mark: a gradient circle badge with a coffee cup
/// glyph inside, standing in for a logo file (none exists in this repo).
/// Reused across the app bar, sign-in, splash-like moments, and admin
/// login so every entry point feels like the same brand.
class CopeiMark extends StatelessWidget {
  const CopeiMark({super.key, this.size = 44, this.steam = false});

  final double size;
  final bool steam;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: AppColors.heroGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.amberDark.withValues(alpha: 0.35),
            blurRadius: size * 0.25,
            offset: Offset(0, size * 0.08),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (steam)
            Positioned(
              top: size * 0.02,
              child: AnimatedSteam(color: Colors.white, size: size * 0.5),
            ),
          Padding(
            padding: EdgeInsets.all(size * 0.22),
            // CustomPaint has no child here, so it needs an explicit size —
            // without one (or a child to size from) it defaults to
            // Size.zero and silently paints nothing.
            child: SizedBox(
              width: size * 0.56,
              height: size * 0.56,
              child: CustomPaint(
                painter: const CoffeeCupPainter(
                  cupColor: AppColors.ink,
                  liquidColor: AppColors.espresso,
                  saucerColor: Colors.transparent,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Scattered coffee-bean texture — a subtle decorative background pattern
/// for hero headers and empty states. Beans are simple two-oval shapes
/// with a center crease, tiled with pseudo-random jitter for an organic
/// (not grid-y) feel, at low opacity so it never fights foreground content.
class BeanPatternPainter extends CustomPainter {
  const BeanPatternPainter({required this.color, this.opacity = 0.12, this.seed = 7});

  final Color color;
  final double opacity;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(seed);
    final paint = Paint()
      ..color = color.withValues(alpha: opacity)
      ..style = PaintingStyle.fill;
    final creasePaint = Paint()
      ..color = color.withValues(alpha: opacity * 1.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    const cell = 56.0;
    final cols = (size.width / cell).ceil() + 1;
    final rows = (size.height / cell).ceil() + 1;

    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        final jitterX = (random.nextDouble() - 0.5) * cell * 0.6;
        final jitterY = (random.nextDouble() - 0.5) * cell * 0.6;
        final cx = col * cell + jitterX;
        final cy = row * cell + jitterY;
        final angle = random.nextDouble() * math.pi;
        final scale = 0.6 + random.nextDouble() * 0.5;
        _drawBean(canvas, Offset(cx, cy), angle, scale, paint, creasePaint);
      }
    }
  }

  void _drawBean(
    Canvas canvas,
    Offset center,
    double angle,
    double scale,
    Paint fillPaint,
    Paint creasePaint,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final w = 14.0 * scale;
    final h = 9.0 * scale;
    final rect = Rect.fromCenter(center: Offset.zero, width: w, height: h);
    canvas.drawOval(rect, fillPaint);
    final path = Path()
      ..moveTo(0, -h / 2)
      ..quadraticBezierTo(w * 0.12, 0, 0, h / 2);
    canvas.drawPath(path, creasePaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant BeanPatternPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.opacity != opacity;
}

/// Convenience widget wrapping [BeanPatternPainter] to fill its parent.
class BeanPattern extends StatelessWidget {
  const BeanPattern({super.key, required this.color, this.opacity = 0.12});

  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: BeanPatternPainter(color: color, opacity: opacity),
        size: Size.infinite,
      ),
    );
  }
}

/// Scalloped/wavy bottom edge clipper — gives hero headers and banners a
/// "menu card torn edge" silhouette instead of a hard rectangle.
class WaveBottomClipper extends CustomClipper<Path> {
  const WaveBottomClipper();

  @override
  Path getClip(Size size) {
    final path = Path()..lineTo(0, size.height - 24);
    const waveCount = 6;
    final waveWidth = size.width / waveCount;
    for (var i = 0; i < waveCount; i++) {
      final x1 = waveWidth * i + waveWidth / 2;
      final y1 = i.isEven ? size.height : size.height - 24;
      final x2 = waveWidth * (i + 1);
      final y2 = size.height - 24;
      path.quadraticBezierTo(x1, y1, x2, y2);
    }
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// A friendly empty-cup illustration (outline only) used by [EmptyState]
/// when nothing else fits — an empty cart, no orders yet, no rewards.
class OutlineCupIllustration extends StatelessWidget {
  const OutlineCupIllustration({super.key, this.size = 96, this.color = AppColors.latte});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _OutlineCupPainter(color: color),
      ),
    );
  }
}

class _OutlineCupPainter extends CustomPainter {
  _OutlineCupPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.045
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawOval(
      Rect.fromLTWH(w * 0.04, h * 0.84, w * 0.92, h * 0.09),
      stroke,
    );

    final cupPath = Path()
      ..moveTo(w * 0.16, h * 0.32)
      ..lineTo(w * 0.80, h * 0.32)
      ..lineTo(w * 0.72, h * 0.80)
      ..quadraticBezierTo(w * 0.70, h * 0.88, w * 0.60, h * 0.88)
      ..lineTo(w * 0.36, h * 0.88)
      ..quadraticBezierTo(w * 0.26, h * 0.88, w * 0.24, h * 0.80)
      ..close();
    canvas.drawPath(cupPath, stroke);

    canvas.drawLine(
      Offset(w * 0.20, h * 0.42),
      Offset(w * 0.76, h * 0.42),
      stroke,
    );

    canvas.drawArc(
      Rect.fromLTWH(w * 0.68, h * 0.40, w * 0.26, h * 0.28),
      -math.pi / 2.4,
      math.pi * 1.4,
      false,
      stroke,
    );

    // A subtle "?" or dashes to read as "empty" — three small dashes
    // where the liquid would be.
    final dash = Paint()
      ..color = color.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.03
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final x = w * (0.34 + i * 0.14);
      canvas.drawLine(
        Offset(x, h * 0.58),
        Offset(x + w * 0.06, h * 0.58),
        dash,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OutlineCupPainter oldDelegate) =>
      oldDelegate.color != color;
}
