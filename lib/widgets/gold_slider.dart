import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class GoldSlider extends StatelessWidget {
  final double value;
  final ValueChanged<double> onChanged;

  const GoldSlider({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SliderTheme(
      data: const SliderThemeData(
        activeTrackColor: AppColors.goldBright,
        inactiveTrackColor: AppColors.trackInactive,
        thumbColor: AppColors.goldBright,
        overlayColor: AppColors.goldGlow,
        thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6),
        trackHeight: 2.5,
        overlayShape: RoundSliderOverlayShape(overlayRadius: 14),
      ),
      child: Slider(value: value, onChanged: onChanged),
    );
  }
}
