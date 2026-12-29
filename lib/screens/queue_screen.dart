import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/player_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/track_tile.dart';

class QueueScreen extends StatelessWidget {
  const QueueScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.watch<PlayerProvider>();
    final queue = p.queue;
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Row(children: [
            const Expanded(child: Text('Черга відтворення',
              style: TextStyle(color: AppColors.textPrimary, fontSize: 22, fontWeight: FontWeight.w700))),
            Text('${queue.length}', style: const TextStyle(color: AppColors.gold)),
          ]),
        ),
        const Divider(color: AppColors.divider, height: 1),
        if (queue.isEmpty)
          const Expanded(child: Center(child: Padding(
            padding: EdgeInsets.all(18),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.queue_music, size: 60, color: AppColors.goldBorder),
              SizedBox(height: 14),
              Text('Черга порожня', style: TextStyle(color: AppColors.textPrimary, fontSize: 18)),
              SizedBox(height: 6),
              Text('Виберіть трек у бібліотеці', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary)),
            ]),
          )))
        else
          Expanded(child: ReorderableListView.builder(
            onReorder: p.reorderQueue,
            buildDefaultDragHandles: false,
            itemCount: queue.length,
            itemBuilder: (_, i) => TrackTile(
              key: ValueKey('${queue[i].id}_$i'),
              track: queue[i],
              isActive: i == p.queueIndex,
              onTap: () => p.playFromQueue(i),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(tooltip: 'Прибрати з черги', onPressed: () => p.removeFromQueue(i),
                  icon: const Icon(Icons.close, color: AppColors.textSecondary, size: 20)),
                ReorderableDragStartListener(index: i,
                  child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.drag_handle, color: AppColors.gold))),
              ]),
            ),
          )),
      ])),
    );
  }
}
