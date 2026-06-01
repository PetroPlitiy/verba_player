import 'dart:math';
import 'package:flutter/material.dart';

class LeafParticle {
  double x;
  double y;
  double vx;       // horizontal velocity
  double vy;       // vertical velocity (gravity)
  double rotation;
  double rotSpeed;
  double opacity;
  double size;
  double swayPhase;
  double swayAmp;
  Color color;
  bool isActive;

  LeafParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.rotation,
    required this.rotSpeed,
    required this.opacity,
    required this.size,
    required this.swayPhase,
    required this.swayAmp,
    required this.color,
    this.isActive = true,
  });

  static final _rng = Random();

  static final _leafColors = [
    const Color(0xFFFFD700),
    const Color(0xFFC9952A),
    const Color(0xFFE8B84B),
    const Color(0xFFAA7820),
    const Color(0xFFFFE066),
    const Color(0xFFD4A017),
  ];

  factory LeafParticle.random(double screenWidth) {
    return LeafParticle(
      x: _rng.nextDouble() * screenWidth,
      y: -20 - _rng.nextDouble() * 200, // Start above screen
      vx: (_rng.nextDouble() - 0.5) * 0.8,
      vy: 0.4 + _rng.nextDouble() * 0.8,
      rotation: _rng.nextDouble() * 2 * pi,
      rotSpeed: (_rng.nextDouble() - 0.5) * 0.06,
      opacity: 0.4 + _rng.nextDouble() * 0.6,
      size: 4 + _rng.nextDouble() * 8,
      swayPhase: _rng.nextDouble() * 2 * pi,
      swayAmp: 0.5 + _rng.nextDouble() * 1.5,
      color: _leafColors[_rng.nextInt(_leafColors.length)],
    );
  }

  /// Update position each frame. [dt] = delta time in seconds.
  void update(double dt, double time, double screenWidth, double screenHeight) {
    // Horizontal sway
    final sway = swayAmp * sin(time * 1.5 + swayPhase);
    x += (vx + sway * dt * 30) * dt * 60;
    y += vy * dt * 60;
    rotation += rotSpeed;

    // Fade near bottom
    if (y > screenHeight * 0.85) {
      opacity -= dt * 1.2;
    }

    // Deactivate when off screen or fully transparent
    if (y > screenHeight + 20 || opacity <= 0) {
      isActive = false;
    }
  }

  void reset(double screenWidth) {
    final rng = Random();
    x = rng.nextDouble() * screenWidth;
    y = -20 - rng.nextDouble() * 100;
    vx = (rng.nextDouble() - 0.5) * 0.8;
    vy = 0.4 + rng.nextDouble() * 0.8;
    rotation = rng.nextDouble() * 2 * pi;
    rotSpeed = (rng.nextDouble() - 0.5) * 0.06;
    opacity = 0.4 + rng.nextDouble() * 0.6;
    size = 4 + rng.nextDouble() * 8;
    swayPhase = rng.nextDouble() * 2 * pi;
    swayAmp = 0.5 + rng.nextDouble() * 1.5;
    color = _leafColors[rng.nextInt(_leafColors.length)];
    isActive = true;
  }
}
