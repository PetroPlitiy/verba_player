import 'package:flutter/material.dart';
import 'music_mood.dart';

class MoodTheme {
  final Color trunkColor;
  final Color leafColor;
  final Color leafColorBright;
  final Color glowColor;
  final Color bgGradientTop;
  final Color bgGradientMid;
  final double glowIntensity;
  final double waveIntensity;
  final List<Color> bgColors;

  const MoodTheme({
    required this.trunkColor,
    required this.leafColor,
    required this.leafColorBright,
    required this.glowColor,
    required this.bgGradientTop,
    required this.bgGradientMid,
    required this.glowIntensity,
    required this.waveIntensity,
    required this.bgColors,
  });

  static MoodTheme of(MusicMood mood) {
    switch (mood) {
      case MusicMood.classical:
        return const MoodTheme(
          trunkColor: Color(0xFF8B6914),
          leafColor: Color(0xFFC9952A),
          leafColorBright: Color(0xFFFFD700),
          glowColor: Color(0xFFC9952A),
          bgGradientTop: Color(0xFF0A0A0A),
          bgGradientMid: Color(0xFF130F00),
          glowIntensity: 0.35,
          waveIntensity: 0.7,
          bgColors: [Color(0xFF0A0A0A), Color(0xFF130F00), Color(0xFF0A0A0A)],
        );

      case MusicMood.ambient:
        return const MoodTheme(
          trunkColor: Color(0xFF1A3A5C),
          leafColor: Color(0xFF5599CC),
          leafColorBright: Color(0xFFAADDFF),
          glowColor: Color(0xFF4488BB),
          bgGradientTop: Color(0xFF050A14),
          bgGradientMid: Color(0xFF0A1525),
          glowIntensity: 0.20,
          waveIntensity: 0.35,
          bgColors: [Color(0xFF050A14), Color(0xFF0A1525), Color(0xFF050A14)],
        );

      case MusicMood.cinematic:
        return const MoodTheme(
          trunkColor: Color(0xFFAA7820),
          leafColor: Color(0xFFFFD700),
          leafColorBright: Color(0xFFFFEE55),
          glowColor: Color(0xFFFFD700),
          bgGradientTop: Color(0xFF0A0800),
          bgGradientMid: Color(0xFF1A1400),
          glowIntensity: 0.55,
          waveIntensity: 1.0,
          bgColors: [Color(0xFF0A0800), Color(0xFF1A1400), Color(0xFF0A0800)],
        );

      case MusicMood.electronic:
        return const MoodTheme(
          trunkColor: Color(0xFF003344),
          leafColor: Color(0xFF00CCFF),
          leafColorBright: Color(0xFF88FFFF),
          glowColor: Color(0xFF00AAFF),
          bgGradientTop: Color(0xFF00050A),
          bgGradientMid: Color(0xFF000A14),
          glowIntensity: 0.65,
          waveIntensity: 1.4,
          bgColors: [Color(0xFF00050A), Color(0xFF000A14), Color(0xFF00050A)],
        );

      case MusicMood.rock:
        return const MoodTheme(
          trunkColor: Color(0xFF5A1A0A),
          leafColor: Color(0xFFCC4422),
          leafColorBright: Color(0xFFFF8844),
          glowColor: Color(0xFFDD3311),
          bgGradientTop: Color(0xFF0A0500),
          bgGradientMid: Color(0xFF150800),
          glowIntensity: 0.5,
          waveIntensity: 1.3,
          bgColors: [Color(0xFF0A0500), Color(0xFF150800), Color(0xFF0A0500)],
        );
    }
  }
}
