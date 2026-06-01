import 'package:flutter/material.dart';
import '../models/track_model.dart';
import '../theme/app_colors.dart';

class TrackTile extends StatelessWidget {
  final TrackModel track;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback? onAddToQueue;
  final Widget? trailing;

  const TrackTile({
    super.key,
    required this.track,
    required this.isActive,
    required this.onTap,
    this.onAddToQueue,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isActive ? AppColors.goldFaint : Colors.transparent,
          border: Border(
            left: BorderSide(color: isActive ? AppColors.gold : Colors.transparent, width: 2),
            bottom: const BorderSide(color: AppColors.divider, width: 0.5),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: isActive ? AppColors.gold.withOpacity(0.2) : AppColors.gold.withOpacity(0.08),
                border: Border.all(color: AppColors.goldBorder, width: 0.8),
              ),
              child: Center(
                child: Text(
                  isActive ? '♪' : '♫',
                  style: TextStyle(fontSize: 18, color: isActive ? AppColors.goldBright : AppColors.gold),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.displayTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isActive ? AppColors.goldBright : AppColors.textPrimary,
                      fontSize: 14,
                      fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    track.displayArtist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (track.formattedDuration.isNotEmpty)
                  Text(track.formattedDuration,
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                if (trailing != null)
                  trailing!
                else if (onAddToQueue != null)
                  GestureDetector(
                    onTap: onAddToQueue,
                    child: Container(
                      margin: const EdgeInsets.only(top: 4),
                      width: 24, height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.goldFaint,
                        border: Border.all(color: AppColors.goldBorder, width: 0.8),
                      ),
                      child: const Center(
                        child: Text('+',
                            style: TextStyle(color: AppColors.gold, fontSize: 16, height: 1.1)),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
