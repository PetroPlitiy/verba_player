import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/player_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/track_tile.dart';

class QueueScreen extends StatelessWidget {
  const QueueScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<PlayerProvider>(builder: (_, p, __) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        body: SafeArea(child: Column(children: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Column(children: [
              Text('VERBA STUDIO', style: TextStyle(color: AppColors.gold, fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 4)),
              SizedBox(height: 3),
              Text('QUEUE', style: TextStyle(color: AppColors.textSecondary, fontSize: 10, letterSpacing: 5)),
            ]),
          ),
          const Divider(color: AppColors.divider, height: 1),

          if (p.queue.isEmpty)
            const Expanded(child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('≡', style: TextStyle(fontSize: 52, color: AppColors.textSecondary)),
              SizedBox(height: 12),
              Text('Черга порожня', style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w600)),
              SizedBox(height: 6),
              Text('Додайте треки з Бібліотеки', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            ])))
          else ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('${p.queue.length} треків',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, letterSpacing: 1)),
              ]),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: p.queue.length,
                itemBuilder: (_, i) => TrackTile(
                  key: ValueKey('${p.queue[i].id}_$i'),
                  track: p.queue[i],
                  isActive: i == p.queueIndex,
                  onTap: () => p.playFromQueue(i),
                  onAddToQueue: () => p.removeFromQueue(i),
                ),
              ),
            ),
          ],
        ])),
      );
    });
  }
}
