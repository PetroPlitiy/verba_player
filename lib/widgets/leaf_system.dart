import 'dart:math';
import 'package:flutter/material.dart';
import '../models/leaf_particle.dart';

class LeafSystem extends StatefulWidget {
  final bool isActive;
  final int maxLeaves;

  const LeafSystem({
    super.key,
    this.isActive = true,
    this.maxLeaves = 30,
  });

  @override
  State<LeafSystem> createState() => _LeafSystemState();
}

class _LeafSystemState extends State<LeafSystem> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  final List<LeafParticle> _leaves = [];
  double _time = 0;
  DateTime _lastTick = DateTime.now();
  final _rng = Random();
  Size _size = Size.zero;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 1))
      ..addListener(_tick)
      ..repeat();

  }

  void _tick() {
    if (!mounted) return;
    final now = DateTime.now();
    final dt = (now.difference(_lastTick).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastTick = now;
    _time += dt;

    final size = _size;
    if (size.isEmpty || (!widget.isActive && _leaves.isEmpty)) return;

    // Spawn new leaves
    if (_leaves.where((l) => l.isActive).length < widget.maxLeaves && widget.isActive) {
      if (_rng.nextDouble() < 0.15) {
        _leaves.add(LeafParticle.random(size.width));
      }
    }

    // Update all leaves
    for (final leaf in _leaves) {
      if (leaf.isActive) {
        leaf.update(dt, _time, size.width, size.height);
      }
    }

    // Remove dead leaves (keep pool small)
    _leaves.removeWhere((l) => !l.isActive);

    setState(() {});
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (_, box) {
      _size = Size(box.maxWidth, box.maxHeight);
      return IgnorePointer(
      child: CustomPaint(
        painter: _LeafPainter(leaves: _leaves.where((l) => l.isActive).toList()),
        size: _size,
      ),
    );
    });
  }
}

class _LeafPainter extends CustomPainter {
  final List<LeafParticle> leaves;
  _LeafPainter({required this.leaves});

  @override
  void paint(Canvas canvas, Size size) {
    for (final leaf in leaves) {
      canvas.save();
      canvas.translate(leaf.x, leaf.y);
      canvas.rotate(leaf.rotation);

      final paint = Paint()
        ..color = leaf.color.withOpacity(leaf.opacity.clamp(0, 1));

      // Leaf shape: oval with a slight point
      final path = Path();
      final s = leaf.size;
      path.moveTo(0, -s);
      path.quadraticBezierTo(s * 0.7, -s * 0.3, 0, s * 0.4);
      path.quadraticBezierTo(-s * 0.7, -s * 0.3, 0, -s);

      // Glow
      canvas.drawPath(
        path,
        Paint()
          ..color = leaf.color.withOpacity(leaf.opacity.clamp(0, 1) * 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawPath(path, paint);

      // Midrib line
      canvas.drawLine(
        Offset(0, -s * 0.8),
        Offset(0, s * 0.3),
        Paint()
          ..color = leaf.color.withOpacity(leaf.opacity.clamp(0, 1) * 0.5)
          ..strokeWidth = 0.6,
      );

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_LeafPainter old) => true;
}
