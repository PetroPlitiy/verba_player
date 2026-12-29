import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/player_provider.dart';
import '../theme/app_colors.dart';
import 'verba_player_screen.dart';
import 'library_screen.dart';
import 'queue_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _idx = 0;
  int _sideIdx = 0;
  bool? _wasWide;

  static const _panels = <Widget>[
    LibraryScreen(), QueueScreen(), SettingsScreen(),
  ];
  static const _labels = ['Треки', 'Черга', 'Налаштування'];
  static const _icons = [Icons.library_music_outlined, Icons.queue_music, Icons.tune];
  Widget _sidePanels(int selected) => IndexedStack(
    index: selected, children: [
      for (var i = 0; i < _panels.length; i++)
        TickerMode(enabled: selected == i, child: _panels[i]),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final wide = box.maxWidth >= 840 && box.maxWidth > box.maxHeight;
      // Transfer the selected list between portrait and landscape.
      if (_wasWide != wide) {
        if (wide && _idx > 0) _sideIdx = _idx - 1;
        if (!wide && _wasWide == true) _idx = _sideIdx + 1;
        _wasWide = wide;
      }
      return Scaffold(
        backgroundColor: AppColors.bg,
        body: SafeArea(
          child: Column(children: [
            Selector<PlayerProvider, String?>(
              selector: (_, p) => p.errorMessage,
              builder: (ctx, error, _) => error == null ? const SizedBox.shrink() : Material(
                color: const Color(0xFF392116),
                child: Padding(padding: const EdgeInsets.only(left: 12), child: Row(children: [
                  const Icon(Icons.info_outline, color: AppColors.gold),
                  const SizedBox(width: 8),
                  Expanded(child: Text(error, maxLines: 2, overflow: TextOverflow.ellipsis)),
                  IconButton(tooltip: 'Закрити повідомлення', onPressed: ctx.read<PlayerProvider>().dismissError, icon: const Icon(Icons.close)),
                ])),
              ),
            ),
            Expanded(child: wide
                ? Row(children: [
                    NavigationRail(
                      backgroundColor: AppColors.tabBar,
                      selectedIndex: _sideIdx,
                      labelType: NavigationRailLabelType.all,
                      selectedIconTheme: const IconThemeData(color: AppColors.goldBright),
                      selectedLabelTextStyle: const TextStyle(color: AppColors.gold, fontSize: 11),
                      unselectedLabelTextStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                      leading: const Padding(
                        padding: EdgeInsets.only(top: 14, bottom: 20),
                        child: Icon(Icons.park_outlined, color: AppColors.goldBright, size: 32),
                      ),
                      destinations: [
                        for (var i = 0; i < _labels.length; i++)
                          NavigationRailDestination(icon: Icon(_icons[i]), label: Text(_labels[i])),
                      ],
                      onDestinationSelected: (index) => setState(() => _sideIdx = index),
                    ),
                    const VerticalDivider(width: 1, color: AppColors.divider),
                    Expanded(flex: 6, child: VerbaPlayerScreen(onOpenLibrary: () => setState(() => _sideIdx = 0))),
                    const VerticalDivider(width: 1, color: AppColors.goldBorder),
                    Expanded(flex: 5, child: _sidePanels(_sideIdx)),
                  ])
                : IndexedStack(
                    index: _idx == 0 ? 0 : 1,
                    children: [
                      TickerMode(enabled: _idx == 0, child: VerbaPlayerScreen(onOpenLibrary: () => setState(() => _idx = 1))),
                      TickerMode(enabled: _idx > 0, child: _sidePanels((_idx - 1).clamp(0, 2))),
                    ],
                  )),
            if (!wide && _idx > 0)
              _MiniPlayer(onOpen: () => setState(() => _idx = 0)),
            if (!wide)
              NavigationBar(
                height: 64,
                backgroundColor: AppColors.tabBar,
                indicatorColor: AppColors.goldFaint,
                selectedIndex: _idx,
                onDestinationSelected: (index) => setState(() => _idx = index),
                destinations: [
                  const NavigationDestination(icon: Icon(Icons.park_outlined), label: 'Плеєр'),
                  for (var i = 0; i < _labels.length; i++)
                    NavigationDestination(icon: Icon(_icons[i]), label: _labels[i]),
                ],
              ),
          ]),
        ),
      );
    });
  }
}

class _MiniPlayer extends StatelessWidget {
  const _MiniPlayer({required this.onOpen});
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) {
    final p = context.watch<PlayerProvider>();
    final track = p.currentTrack;
    if (track == null) return const SizedBox.shrink();
    return Material(
      color: AppColors.surface,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        LinearProgressIndicator(value: p.progress, minHeight: 2, color: AppColors.gold),
        InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
            child: Row(children: [
              const Icon(Icons.music_note, color: AppColors.gold, size: 29),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(track.displayTitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                Text(track.displayArtist, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              ])),
              IconButton(tooltip: p.isPlaying ? 'Пауза' : 'Відтворити',
                onPressed: p.togglePlay, icon: Icon(p.isPlaying ? Icons.pause : Icons.play_arrow, color: AppColors.goldBright)),
              IconButton(tooltip: 'Наступний', onPressed: p.next,
                icon: const Icon(Icons.skip_next, color: AppColors.gold)),
            ]),
          ),
        ),
      ]),
    );
  }
}
