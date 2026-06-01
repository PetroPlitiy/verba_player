import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../providers/player_provider.dart';
import '../theme/app_colors.dart';
import '../models/track_model.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  String _search = '';
  bool _showFavoritesOnly = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() { _tabCtrl.dispose(); super.dispose(); }

  // ── Додати папку ─────────────────────────────────────────────────
  Future<void> _pickFolder(PlayerProvider p) async {
    final dir = await FilePicker.platform.getDirectoryPath();
    if (dir == null) return;
    await p.addFolder(dir);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Папку додано: ${dir.split('/').last}'),
          backgroundColor: const Color(0xFF1A1200),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ── Контекстне меню треку ────────────────────────────────────────
  void _showTrackMenu(BuildContext ctx, TrackModel track, PlayerProvider p) {
    showModalBottomSheet(
      context: ctx,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF110E00),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.goldBorder, width: 0.8),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 3, margin: const EdgeInsets.only(top: 12, bottom: 4),
            decoration: BoxDecoration(color: AppColors.gold.withOpacity(0.4), borderRadius: BorderRadius.circular(2))),
          // Назва треку
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Text(track.displayTitle,
              style: const TextStyle(color: AppColors.gold, fontSize: 13, fontWeight: FontWeight.w600),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          const Divider(color: AppColors.divider, height: 1),
          _SheetItem(icon: '▶', label: 'Відтворити зараз',
            onTap: () { p.playFromLibrary(p.library, p.library.indexOf(track)); Navigator.pop(ctx); }),
          _SheetItem(icon: '➕', label: 'Додати до черги',
            onTap: () { p.addToQueue(track); Navigator.pop(ctx); }),
          _SheetItem(
            icon: p.isFavorite(track.id) ? '♥' : '♡',
            label: p.isFavorite(track.id) ? 'Прибрати з улюблених' : 'Додати до улюблених',
            onTap: () { p.toggleFavorite(track.id); Navigator.pop(ctx); }),
          const Divider(color: AppColors.divider, height: 1),
          _SheetItem(
            icon: '🗑', label: 'Видалити з бібліотеки',
            color: Colors.redAccent,
            onTap: () {
              Navigator.pop(ctx);
              _confirmDelete(ctx, track, p);
            }),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }

  void _confirmDelete(BuildContext ctx, TrackModel track, PlayerProvider p) {
    showDialog(
      context: ctx,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF110E00),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.goldBorder)),
        title: const Text('Видалити трек?',
          style: TextStyle(color: AppColors.textPrimary, fontSize: 16)),
        content: Text('«${track.displayTitle}» буде видалено з бібліотеки.',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Скасувати', style: TextStyle(color: AppColors.textSecondary))),
          TextButton(
            onPressed: () { p.removeFromLibrary(track.id); Navigator.pop(ctx); },
            child: const Text('Видалити', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w700))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PlayerProvider>(builder: (_, p, __) {
      final source = _showFavoritesOnly ? p.favorites : p.library;
      final filtered = _search.isEmpty
          ? source
          : source.where((t) =>
              t.displayTitle.toLowerCase().contains(_search.toLowerCase()) ||
              t.displayArtist.toLowerCase().contains(_search.toLowerCase())).toList();

      return Scaffold(
        backgroundColor: AppColors.bg,
        body: SafeArea(child: Column(children: [

          // ── Заголовок ─────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Icon(Icons.keyboard_arrow_down, color: AppColors.textSecondary, size: 24),
              Column(children: [
                const Text('VERBA STUDIO',
                  style: TextStyle(color: AppColors.gold, fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 3)),
                Text(_showFavoritesOnly ? 'УЛЮБЛЕНІ' : 'КОЛЕКЦІЯ',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 9, letterSpacing: 5)),
              ]),
              // Кнопка фільтру улюблених
              GestureDetector(
                onTap: () => setState(() => _showFavoritesOnly = !_showFavoritesOnly),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 34, height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _showFavoritesOnly ? AppColors.gold.withOpacity(0.25) : AppColors.goldFaint,
                    border: Border.all(
                      color: _showFavoritesOnly ? AppColors.gold : AppColors.goldBorder,
                      width: _showFavoritesOnly ? 1.5 : 0.8),
                    boxShadow: _showFavoritesOnly
                        ? [BoxShadow(color: AppColors.gold.withOpacity(0.3), blurRadius: 10)] : null,
                  ),
                  child: Center(child: Text(
                    _showFavoritesOnly ? '♥' : '♡',
                    style: TextStyle(fontSize: 16,
                      color: _showFavoritesOnly ? AppColors.goldBright : AppColors.textSecondary))),
                ),
              ),
            ]),
          ),

          const SizedBox(height: 12),

          // ── Таби ─────────────────────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: const Color(0x0DFFFFFF),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.goldBorder, width: 0.8),
            ),
            child: TabBar(
              controller: _tabCtrl,
              indicator: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(colors: [Color(0xFFC9952A), Color(0xFFAA7A15)]),
              ),
              dividerColor: Colors.transparent,
              labelColor: Colors.black,
              unselectedLabelColor: AppColors.textSecondary,
              labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              unselectedLabelStyle: const TextStyle(fontSize: 12),
              tabs: const [Tab(text: 'Всі треки'), Tab(text: 'Плейлисти'), Tab(text: 'Альбоми')],
            ),
          ),

          const SizedBox(height: 10),

          // ── Пошук + кнопки додавання ──────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              // Пошук
              Expanded(
                child: Container(
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0x0DFFFFFF),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.goldBorder, width: 0.8),
                  ),
                  child: TextField(
                    style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                    decoration: const InputDecoration(
                      hintText: 'Пошук треків...',
                      hintStyle: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                      prefixIcon: Icon(Icons.search, color: AppColors.textSecondary, size: 18),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 10),
                    ),
                    onChanged: (v) => setState(() => _search = v),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Меню додавання
              GestureDetector(
                onTap: () => _showAddMenu(context, p),
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFFC9952A), Color(0xFFAA7A15)]),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.add, color: Colors.black, size: 18),
                    SizedBox(width: 4),
                    Text('Додати', style: TextStyle(color: Colors.black, fontSize: 12, fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
            ]),
          ),

          const SizedBox(height: 6),

          // ── Лічильник ─────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _showFavoritesOnly
                    ? '${filtered.length} улюблених'
                    : '${filtered.length} треків',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 11, letterSpacing: 1)),
            ),
          ),

          const SizedBox(height: 4),

          // ── Список ────────────────────────────────────────
          Expanded(
            child: filtered.isEmpty
                ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(_showFavoritesOnly ? '♡' : '♫',
                      style: const TextStyle(fontSize: 48, color: AppColors.textSecondary)),
                    const SizedBox(height: 12),
                    Text(
                      _showFavoritesOnly ? 'Немає улюблених' : 'Бібліотека порожня',
                      style: const TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text(
                      _showFavoritesOnly
                          ? 'Натисніть ♡ на треку щоб додати'
                          : 'Натисніть "+ Додати" щоб обрати файли або папку',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  ]))
                : ListView.separated(
                    itemCount: filtered.length,
                    padding: const EdgeInsets.only(bottom: 16),
                    separatorBuilder: (_, __) => const Divider(color: AppColors.divider, height: 0.5, indent: 16),
                    itemBuilder: (ctx, i) {
                      final track = filtered[i];
                      return Dismissible(
                        key: ValueKey(track.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          color: Colors.red.withOpacity(0.15),
                          child: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 26),
                        ),
                        confirmDismiss: (_) async {
                          _confirmDelete(ctx, track, p);
                          return false; // діалог вирішує
                        },
                        child: _TrackCard(
                          track: track,
                          isActive: p.currentTrack?.id == track.id,
                          isPlaying: p.isPlaying && p.currentTrack?.id == track.id,
                          isFav: p.isFavorite(track.id),
                          onTap: () => p.playFromLibrary(filtered, i),
                          onMenu: () => _showTrackMenu(ctx, track, p),
                        ),
                      );
                    },
                  ),
          ),
        ])),
      );
    });
  }

  void _showAddMenu(BuildContext ctx, PlayerProvider p) {
    showModalBottomSheet(
      context: ctx,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF110E00),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.goldBorder, width: 0.8),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 3, margin: const EdgeInsets.only(top: 12, bottom: 8),
            decoration: BoxDecoration(color: AppColors.gold.withOpacity(0.4), borderRadius: BorderRadius.circular(2))),
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text('ДОДАТИ МУЗИКУ',
              style: TextStyle(color: AppColors.gold, fontSize: 11, letterSpacing: 3, fontWeight: FontWeight.w700)),
          ),
          const Divider(color: AppColors.divider, height: 1),
          _SheetItem(
            icon: '🎵',
            label: 'Вибрати файли',
            sub: 'MP3, WAV, FLAC та інші',
            onTap: () { Navigator.pop(ctx); p.pickFiles(); },
          ),
          _SheetItem(
            icon: '📁',
            label: 'Вибрати папку',
            sub: 'Імпортувати всі аудіофайли з папки',
            onTap: () { Navigator.pop(ctx); _pickFolder(p); },
          ),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }
}

// ── Картка треку ─────────────────────────────────────────────────
class _TrackCard extends StatelessWidget {
  final TrackModel track;
  final bool isActive;
  final bool isPlaying;
  final bool isFav;
  final VoidCallback onTap;
  final VoidCallback onMenu;

  const _TrackCard({
    required this.track, required this.isActive, required this.isPlaying,
    required this.isFav, required this.onTap, required this.onMenu,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onMenu,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        color: isActive ? AppColors.goldFaint : Colors.transparent,
        child: Row(children: [
          // Обкладинка
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              gradient: LinearGradient(colors: isActive
                  ? [const Color(0xFFC9952A), const Color(0xFF6B4E10)]
                  : [const Color(0xFF1A1A0A), const Color(0xFF0F0F08)]),
              border: Border.all(color: AppColors.goldBorder, width: 0.8),
            ),
            child: Center(child: Text(
              isPlaying ? '▶' : '♫',
              style: TextStyle(fontSize: 20, color: isActive ? Colors.black : AppColors.gold))),
          ),
          const SizedBox(width: 12),
          // Інформація
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(track.displayTitle,
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isActive ? AppColors.goldBright : AppColors.textPrimary,
                fontSize: 14, fontWeight: isActive ? FontWeight.w700 : FontWeight.w500)),
            const SizedBox(height: 3),
            Text(track.displayArtist,
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
          ])),
          // Права частина
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            if (track.formattedDuration.isNotEmpty)
              Text(track.formattedDuration,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
            const SizedBox(height: 4),
            Row(mainAxisSize: MainAxisSize.min, children: [
              if (isFav)
                const Text('♥', style: TextStyle(fontSize: 12, color: AppColors.gold)),
              const SizedBox(width: 4),
              GestureDetector(
                onTap: onMenu,
                child: const Icon(Icons.more_vert, color: AppColors.textSecondary, size: 18)),
            ]),
          ]),
        ]),
      ),
    );
  }
}

// ── Пункт нижнього меню ──────────────────────────────────────────
class _SheetItem extends StatelessWidget {
  final String icon;
  final String label;
  final String? sub;
  final VoidCallback onTap;
  final Color? color;
  const _SheetItem({required this.icon, required this.label, required this.onTap, this.sub, this.color});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        child: Row(children: [
          Text(icon, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(
              color: color ?? AppColors.textPrimary, fontSize: 15,
              fontWeight: color != null ? FontWeight.w600 : FontWeight.normal)),
            if (sub != null)
              Text(sub!, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
          ])),
        ]),
      ),
    );
  }
}

// ── Мінівізуалізатор ─────────────────────────────────────────────
class _MiniWaveform extends StatefulWidget {
  final bool isPlaying;
  const _MiniWaveform({required this.isPlaying});
  @override
  State<_MiniWaveform> createState() => _MiniWaveformState();
}

class _MiniWaveformState extends State<_MiniWaveform> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  @override
  void initState() { super.initState(); _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..repeat(); }
  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Row(
        children: List.generate(12, (i) {
          final h = widget.isPlaying
              ? 4.0 + sin(_ctrl.value * 2 * pi + i * 0.7).abs() * 8
              : 4.0 + sin(i * 0.8).abs() * 4;
          return Container(
            width: 2, height: h, margin: const EdgeInsets.only(right: 2),
            decoration: BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.circular(1)));
        }),
      ),
    );
  }
}
