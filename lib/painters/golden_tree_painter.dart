import 'dart:math';
import 'package:flutter/material.dart';
import '../models/mood_theme.dart';
import '../models/music_mood.dart';

class GoldenTreePainter extends CustomPainter {
  final double sway;
  final double glow;
  final bool isPlaying;
  final MusicMood mood;

  GoldenTreePainter({
    required this.sway,
    required this.glow,
    required this.isPlaying,
    this.mood = MusicMood.classical,
  });

  Color get _gold => MoodTheme.of(mood).leafColor;
  Color get _goldBright => MoodTheme.of(mood).leafColorBright;
  Color get _goldDark => MoodTheme.of(mood).trunkColor;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height;

    _drawRoots(canvas, cx, cy, size);
    _drawGlow(canvas, cx, cy * 0.45, size);
    _drawVisualizerBase(canvas, cx, cy, size);
    _drawBranch(canvas, Offset(cx, cy * 0.98), -pi / 2, size.height * 0.38, 7, 7);
    _drawLeafClusters(canvas, cx, cy, size);
    _drawParticles(canvas, size);
  }

  void _drawGlow(Canvas canvas, double cx, double cy, Size size) {
    final glowIntensity = isPlaying ? 0.12 + glow * 0.1 : 0.06;
    for (int i = 5; i > 0; i--) {
      final paint = Paint()
        ..color = _gold.withOpacity(glowIntensity * i / 5)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 30.0 * i);
      canvas.drawCircle(Offset(cx, cy), size.width * 0.25 * i / 3, paint);
    }
  }

  void _drawBranch(Canvas canvas, Offset start, double angle, double length, double width, int depth) {
    if (depth == 0 || length < 6) return;

    final swayOffset = sin(sway * pi * 2) * 0.04 * (7 - depth);
    final end = Offset(
      start.dx + cos(angle + swayOffset) * length,
      start.dy + sin(angle + swayOffset) * length,
    );

    // Branch color: brighter at tips
    final t = 1 - depth / 7.0;
    final color = Color.lerp(_goldDark, _goldBright, t)!;

    final paint = Paint()
      ..color = color.withOpacity(0.85)
      ..strokeWidth = width.toDouble()
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Glow on branch
    final glowPaint = Paint()
      ..color = _gold.withOpacity(0.15)
      ..strokeWidth = width * 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

    canvas.drawLine(start, end, glowPaint);
    canvas.drawLine(start, end, paint);

    if (depth > 1) {
      final spread = 0.28 + (7 - depth) * 0.04;
      _drawBranch(canvas, end, angle - spread, length * 0.68, width * 0.68, depth - 1);
      _drawBranch(canvas, end, angle + spread, length * 0.68, width * 0.68, depth - 1);
      if (depth > 4) {
        _drawBranch(canvas, end, angle, length * 0.72, width * 0.65, depth - 1);
      }
    }
  }

  void _drawLeafClusters(Canvas canvas, double cx, double cy, Size size) {
    final rng = Random(42);
    final leafPositions = _getLeafPositions(cx, cy, size);

    for (final pos in leafPositions) {
      final swayX = sin(sway * pi * 2 + pos.dx * 0.01) * 3;
      final swayY = cos(sway * pi * 2 + pos.dy * 0.01) * 2;
      final lx = pos.dx + swayX;
      final ly = pos.dy + swayY;

      final t = rng.nextDouble();
      final leafColor = Color.lerp(_gold, _goldBright, t)!;
      final leafSize = 2.5 + rng.nextDouble() * 4;

      // Glow
      canvas.drawCircle(
        Offset(lx, ly),
        leafSize * 2,
        Paint()
          ..color = leafColor.withOpacity(0.08)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );

      // Leaf
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(lx, ly),
          width: leafSize * 1.6,
          height: leafSize,
        ),
        Paint()..color = leafColor.withOpacity(0.7 + t * 0.3),
      );
    }
  }

  List<Offset> _getLeafPositions(double cx, double cy, Size size) {
    final rng = Random(99);
    final positions = <Offset>[];
    final centerY = cy * 0.45;

    // Dense leaf cloud
    for (int i = 0; i < 180; i++) {
      final angle = rng.nextDouble() * pi * 2;
      final dist = rng.nextDouble() * size.width * 0.38;
      final x = cx + cos(angle) * dist;
      final y = centerY + sin(angle) * dist * 0.7;
      // More leaves at top, sparser at bottom
      if (y < centerY + size.height * 0.15) {
        positions.add(Offset(x, y));
      }
    }
    return positions;
  }

  void _drawRoots(Canvas canvas, double cx, double cy, Size size) {
    final paint = Paint()
      ..color = _goldDark.withOpacity(0.5)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final glowPaint = Paint()
      ..color = _gold.withOpacity(0.1)
      ..strokeWidth = 8
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    final rootData = [
      [cx, cy, cx - size.width * 0.22, cy + size.height * 0.06],
      [cx, cy, cx + size.width * 0.22, cy + size.height * 0.06],
      [cx, cy, cx - size.width * 0.12, cy + size.height * 0.09],
      [cx, cy, cx + size.width * 0.12, cy + size.height * 0.09],
      [cx, cy, cx - size.width * 0.32, cy + size.height * 0.04],
      [cx, cy, cx + size.width * 0.32, cy + size.height * 0.04],
    ];

    for (final r in rootData) {
      final path = Path();
      path.moveTo(r[0], r[1]);
      path.quadraticBezierTo(
        (r[0] + r[2]) / 2, r[1] + (r[3] - r[1]) * 0.3,
        r[2], r[3],
      );
      canvas.drawPath(path, glowPaint);
      canvas.drawPath(path, paint);
    }
  }

  void _drawVisualizerBase(Canvas canvas, double cx, double cy, Size size) {
    final barCount = 18;
    final barMaxH = size.height * 0.09;
    final barW = size.width * 0.022;
    final spacing = size.width * 0.032;
    final totalW = barCount * (barW + spacing);
    final startX = cx - totalW / 2;
    final rng = Random(isPlaying ? (sway * 100).toInt() : 42);

    for (int i = 0; i < barCount; i++) {
      final t = sin((i / barCount) * pi); // bell curve
      final h = barMaxH * (0.15 + t * (isPlaying ? (0.5 + rng.nextDouble() * 0.5) : 0.3));
      final x = startX + i * (barW + spacing);
      final color = Color.lerp(_gold, _goldBright, t)!;

      // Glow
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x - 1, cy - h - 1, barW + 2, h + 2),
          const Radius.circular(3),
        ),
        Paint()
          ..color = color.withOpacity(0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, cy - h, barW, h),
          const Radius.circular(3),
        ),
        Paint()..color = color.withOpacity(0.8),
      );
    }
  }

  void _drawParticles(Canvas canvas, Size size) {
    final rng = Random(77);
    for (int i = 0; i < 25; i++) {
      final x = rng.nextDouble() * size.width;
      final baseY = rng.nextDouble() * size.height * 0.8;
      final floatY = baseY - sin(sway * pi * 2 + i * 0.5) * 8;
      final r = 1.0 + rng.nextDouble() * 2.5;
      final opacity = 0.2 + rng.nextDouble() * 0.5;

      canvas.drawCircle(
        Offset(x, floatY),
        r,
        Paint()..color = _goldBright.withOpacity(opacity * (isPlaying ? 1.0 : 0.4)),
      );
    }
  }

  @override
  bool shouldRepaint(GoldenTreePainter old) =>
      old.sway != sway || old.glow != glow || old.isPlaying != isPlaying || old.mood != mood;
}
