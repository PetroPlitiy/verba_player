import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/player_provider.dart';
import '../theme/app_colors.dart';
import '../models/track_model.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  int _tab = 0;
  String _search = '';
  bool _favoritesOnly = false;
  String? _collection;
  bool _sortByName = false;

  Future<void> _import(PlayerProvider p, bool folder) async {
    final count = folder ? await p.pickFolder() : await p.pickFiles();
    if (!mounted) return;
    if (count > 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Додано треків: $count')));
    }
  }

  Future<String?> _createPlaylist(PlayerProvider p) async {
    String name = '';
    final result = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Новий плейлист'),
      content: TextField(
        autofocus: true, maxLength: 60, onChanged: (v) => name = v,
        decoration: const InputDecoration(hintText: 'Назва'), onSubmitted: (_) => Navigator.pop(ctx, name),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Скасувати')),
        FilledButton(onPressed: () => Navigator.pop(ctx, name), child: const Text('Створити')),
      ],
    ));
    if (!mounted || result == null) return null;
    final trimmed = result.trim();
    if (!p.createPlaylist(trimmed)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Введіть унікальну непорожню назву.')));
      return null;
    }
    return trimmed;
  }

  Future<void> _addToPlaylist(PlayerProvider p, TrackModel t) async {
    final chosen = await showModalBottomSheet<String>(context: context, builder: (ctx) => SafeArea(
      child: ListView(shrinkWrap: true, children: [
        const ListTile(title: Text('Додати до плейлиста', style: TextStyle(color: AppColors.gold))),
        ListTile(leading: const Icon(Icons.add), title: const Text('Створити плейлист'),
          onTap: () => Navigator.pop(ctx, '')),
        for (final name in p.playlistNames)
          ListTile(leading: const Icon(Icons.playlist_play), title: Text(name), onTap: () => Navigator.pop(ctx, name)),
      ]),
    ));
    if (!mounted || chosen == null) return;
    final name = chosen.isEmpty ? await _createPlaylist(p) : chosen;
    if (name != null) p.addToPlaylist(name, t.id);
  }

  Future<void> _confirmDelete(PlayerProvider p, TrackModel t) async {
    final yes = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Видалити трек?'),
      content: Text('«${t.displayTitle}» буде прибрано з бібліотеки, черги та плейлистів. Оригінал музичного файла залишиться на пристрої.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Скасувати')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Видалити', style: TextStyle(color: Colors.redAccent))),
      ],
    ));
    if (yes == true) await p.removeFromLibrary(t.id);
  }

  List<TrackModel> _filtered(List<TrackModel> input) {
    final search = _search.trim().toLowerCase();
    final tracks = input.where((t) => search.isEmpty ||
      [t.displayTitle, t.displayArtist, t.album ?? ''].any((s) => s.toLowerCase().contains(search))).toList();
    if (_sortByName) tracks.sort((a, b) => a.displayTitle.toLowerCase().compareTo(b.displayTitle.toLowerCase()));
    return tracks;
  }

  Widget _trackList(PlayerProvider p, List<TrackModel> source, {String? playlist}) {
    final tracks = _filtered(source);
    if (tracks.isEmpty) return Center(child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.library_music_outlined, color: AppColors.goldBorder, size: 52),
        const SizedBox(height: 14),
        Text(_search.isNotEmpty ? 'Нічого не знайдено' : 'Тут поки немає треків',
          style: const TextStyle(color: AppColors.textPrimary, fontSize: 17)),
        const SizedBox(height: 6),
        Text(playlist != null ? 'Додавайте треки через меню «⋮» у бібліотеці.' : 'Імпортуйте аудіофайли або виберіть інший фільтр.',
          textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
      ]),
    ));
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
        child: Row(children: [
          Expanded(child: Text('${tracks.length} треків', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12))),
          TextButton.icon(onPressed: () => p.playFromLibrary(tracks, 0), icon: const Icon(Icons.play_arrow, size: 20), label: const Text('Слухати')),
        ]),
      ),
      Expanded(
        child: ListView.separated(
          itemCount: tracks.length,
          separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.divider, indent: 74),
          itemBuilder: (ctx, i) {
            final t = tracks[i];
            final active = p.currentTrack?.id == t.id;
            return ListTile(
              key: ValueKey(t.id),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              tileColor: active ? AppColors.goldFaint : null,
              leading: Container(
                width: 48, height: 48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.goldBorder),
                  gradient: const LinearGradient(colors: [Color(0xFF30250A), Color(0xFF141007)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                ),
                child: Icon(active && p.isPlaying ? Icons.graphic_eq : Icons.music_note, color: AppColors.gold),
              ),
              title: Text(t.displayTitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: active ? AppColors.goldBright : AppColors.textPrimary, fontWeight: FontWeight.w600)),
              subtitle: Text(t.displayArtist, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              onTap: () => p.playFromLibrary(tracks, i),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                if (t.formattedDuration.isNotEmpty)
                  Text(t.formattedDuration, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                IconButton(
                  tooltip: p.isFavorite(t.id) ? 'Прибрати з улюблених' : 'Улюблене',
                  onPressed: () => p.toggleFavorite(t.id), padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 38, minHeight: 44),
                  icon: Icon(p.isFavorite(t.id) ? Icons.favorite : Icons.favorite_border, color: AppColors.gold, size: 20),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Дії з треком',
                  onSelected: (action) {
                    switch (action) {
                      case 'queue': p.addToQueue(t); break;
                      case 'playlist': _addToPlaylist(p, t); break;
                      case 'remove_playlist': if (playlist != null) p.removeFromPlaylist(playlist, t.id); break;
                      case 'delete': _confirmDelete(p, t); break;
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'queue', child: Text('Додати до черги')),
                    const PopupMenuItem(value: 'playlist', child: Text('Додати до плейлиста')),
                    if (playlist != null) const PopupMenuItem(value: 'remove_playlist', child: Text('Прибрати з плейлиста')),
                    const PopupMenuItem(value: 'delete', child: Text('Видалити з бібліотеки')),
                  ],
                ),
              ]),
            );
          },
        ),
      ),
    ]);
  }

  Widget _collections(PlayerProvider p, Map<String, List<TrackModel>> groups) {
    final names = groups.keys.where((name) => name.toLowerCase().contains(_search.toLowerCase())).toList();
    if (names.isEmpty) return const Center(child: Text('Колекцій поки немає', style: TextStyle(color: AppColors.textSecondary)));
    return LayoutBuilder(builder: (_, b) {
      return GridView.builder(
        padding: const EdgeInsets.all(14),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: b.maxWidth >= 620 ? 3 : 2,
          crossAxisSpacing: 10, mainAxisSpacing: 10, mainAxisExtent: 122,
        ),
        itemCount: names.length,
        itemBuilder: (_, i) {
          final name = names[i];
          return Material(
            color: AppColors.surface, borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => setState(() { _collection = name; _search = ''; }),
              child: Padding(padding: const EdgeInsets.all(12), child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(_tab == 1 ? Icons.playlist_play : Icons.album_outlined, color: AppColors.goldBright, size: 28),
                  const Spacer(),
                  Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                  Text('${groups[name]!.length} треків', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ],
              )),
            ),
          );
        },
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PlayerProvider>();
    final groups = <String, List<TrackModel>>{};
    if (_tab == 1) {
      for (final name in p.playlistNames) { groups[name] = p.playlistTracks(name); }
    } else if (_tab == 2) {
      for (final track in p.library) {
        final name = (track.album ?? '').trim();
        groups.putIfAbsent(name.isEmpty ? 'Без альбому' : name, () => []).add(track);
      }
    }
    final selected = _collection != null && groups.containsKey(_collection) ? _collection : null;
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 6),
          child: Row(children: [
            const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Бібліотека', style: TextStyle(color: AppColors.textPrimary, fontSize: 25, fontWeight: FontWeight.w700)),
              Text('VERBA PLAYER', style: TextStyle(color: AppColors.gold, fontSize: 10, letterSpacing: 3)),
            ])),
            if (p.isImporting)
              const Padding(padding: EdgeInsets.all(8), child: SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2)))
            else PopupMenuButton<bool>(
              tooltip: 'Імпортувати музику',
              icon: const Icon(Icons.add_circle_outline, color: AppColors.goldBright, size: 32),
              onSelected: (folder) => _import(p, folder),
              itemBuilder: (_) => const [
                PopupMenuItem(value: false, child: Text('Вибрати аудіофайли')),
                PopupMenuItem(value: true, child: Text('Імпортувати папку')),
              ],
            ),
          ]),
        ),
        const SizedBox(height: 4),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Row(children: [
          for (var i = 0; i < 3; i++)
            Expanded(child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: ChoiceChip(
                label: Text(const ['Треки', 'Плейлисти', 'Альбоми'][i], maxLines: 1, overflow: TextOverflow.ellipsis),
                selected: _tab == i, onSelected: (_) => setState(() { _tab = i; _collection = null; _search = ''; }),
                showCheckmark: false, selectedColor: AppColors.goldFaint, labelStyle: TextStyle(color: _tab == i ? AppColors.goldBright : AppColors.textSecondary, fontSize: 12),
              ),
            )),
        ])),
        const SizedBox(height: 8),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: Row(children: [
          Expanded(child: TextField(
            key: ValueKey('search_${_tab}_$_collection'),
            onChanged: (v) => setState(() => _search = v),
            decoration: InputDecoration(
              hintText: 'Пошук', isDense: true, prefixIcon: const Icon(Icons.search),
              filled: true, fillColor: AppColors.surface, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          )),
          if (_tab == 0) IconButton(tooltip: 'Лише улюблені', onPressed: () => setState(() => _favoritesOnly = !_favoritesOnly),
            icon: Icon(_favoritesOnly ? Icons.favorite : Icons.favorite_border, color: AppColors.gold)),
          IconButton(tooltip: 'Сортувати за назвою', onPressed: () => setState(() => _sortByName = !_sortByName),
            icon: Icon(Icons.sort_by_alpha, color: _sortByName ? AppColors.goldBright : AppColors.textSecondary)),
        ])),
        if (_tab == 1 && selected == null) Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Align(alignment: Alignment.centerLeft, child: TextButton.icon(
            icon: const Icon(Icons.add), label: const Text('Новий плейлист'), onPressed: () => _createPlaylist(p),
          )),
        ),
        if (selected != null) Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
          child: Row(children: [
            IconButton(tooltip: 'До колекцій', onPressed: () => setState(() { _collection = null; _search = ''; }), icon: const Icon(Icons.arrow_back)),
            Expanded(child: Text(selected, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, color: AppColors.gold))),
            if (_tab == 1) IconButton(
              tooltip: 'Видалити плейлист', icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final yes = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
                  title: const Text('Видалити плейлист?'), content: Text('«$selected». Музика залишиться у бібліотеці.'),
                  actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Скасувати')),
                    TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Видалити'))],
                ));
                if (yes == true && mounted) { p.deletePlaylist(selected); setState(() => _collection = null); }
              },
            ),
          ]),
        ),
        Expanded(child: _tab == 0
          ? _trackList(p, _favoritesOnly ? p.favorites : p.library)
          : selected != null
            ? _trackList(p, groups[selected]!, playlist: _tab == 1 ? selected : null)
            : _collections(p, groups)),
      ])),
    );
  }
}
