import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/track_model.dart';

enum PlayerRepeatMode { none, one, all }

// Пресети еквалайзера (підсилення в дБ для кожної смуги)
enum EqPreset { flat, classical, bassBost, electronic, rock, custom }

extension EqPresetExt on EqPreset {
  String get nameUa {
    switch (this) {
      case EqPreset.flat:       return 'Плоский';
      case EqPreset.classical:  return 'Класика';
      case EqPreset.bassBost:   return 'Бас';
      case EqPreset.electronic: return 'Електро';
      case EqPreset.rock:       return 'Рок';
      case EqPreset.custom:     return 'Власний';
    }
  }
  String get icon {
    switch (this) {
      case EqPreset.flat:       return '➖';
      case EqPreset.classical:  return '🎼';
      case EqPreset.bassBost:   return '🔊';
      case EqPreset.electronic: return '⚡';
      case EqPreset.rock:       return '🎸';
      case EqPreset.custom:     return '✦';
    }
  }
}

class PlayerProvider extends ChangeNotifier {
  // Еквалайзер підключається до аудіо-пайплайну
  final AndroidEqualizer _equalizer = AndroidEqualizer();

  late final AudioPlayer _player;

  List<TrackModel> _library = [];
  List<TrackModel> _queue = [];
  int _queueIndex = 0;
  bool _isShuffled = false;
  PlayerRepeatMode _repeatMode = PlayerRepeatMode.none;
  double _volume = 1.0;
  Set<String> _favorites = {};
  EqPreset _eqPreset = EqPreset.flat;
  bool _eqEnabled = false;

  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _isPlaying = false;
  bool _isLoading = false;

  // Getters
  List<TrackModel> get library => _library;
  List<TrackModel> get queue => _queue;
  int get queueIndex => _queueIndex;
  TrackModel? get currentTrack =>
      _queue.isNotEmpty && _queueIndex < _queue.length ? _queue[_queueIndex] : null;
  bool get isPlaying => _isPlaying;
  bool get isLoading => _isLoading;
  bool get isShuffled => _isShuffled;
  PlayerRepeatMode get repeatMode => _repeatMode;
  double get volume => _volume;
  EqPreset get eqPreset => _eqPreset;
  bool get eqEnabled => _eqEnabled;
  AndroidEqualizer get equalizer => _equalizer;
  Duration get position => _position;
  Duration get duration => _duration;
  double get progress =>
      _duration.inMilliseconds > 0 ? _position.inMilliseconds / _duration.inMilliseconds : 0;
  bool isFavorite(String? id) => id != null && _favorites.contains(id);
  List<TrackModel> get favorites =>
      _library.where((t) => _favorites.contains(t.id)).toList();

  PlayerProvider() {
    _player = AudioPlayer(
      audioPipeline: AudioPipeline(
        androidAudioEffects: [_equalizer],
      ),
    );
    _initStreams();
    _loadSaved();
  }

  void _initStreams() {
    _player.positionStream.listen((pos) { _position = pos; notifyListeners(); });
    _player.durationStream.listen((dur) { if (dur != null) _duration = dur; notifyListeners(); });
    _player.playingStream.listen((p) { _isPlaying = p; notifyListeners(); });
    _player.processingStateStream.listen((s) {
      if (s == ProcessingState.completed) _onFinished();
    });
  }

  void _onFinished() {
    switch (_repeatMode) {
      case PlayerRepeatMode.one:
        _player.seek(Duration.zero); _player.play(); break;
      case PlayerRepeatMode.all:
        next(); break;
      case PlayerRepeatMode.none:
        if (_queueIndex < _queue.length - 1) next();
        else { _isPlaying = false; notifyListeners(); }
    }
  }

  // ── Збереження / завантаження ─────────────────────────────────────
  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList('library') ?? [];
    _library = saved.map((s) {
      final m = jsonDecode(s);
      return TrackModel(id: m['id'], uri: m['uri'], title: m['title'],
        artist: m['artist'], album: m['album'], durationMs: m['durationMs']);
    }).toList();
    _favorites = (prefs.getStringList('favorites') ?? []).toSet();
    _volume = prefs.getDouble('volume') ?? 1.0;
    _eqEnabled = prefs.getBool('eqEnabled') ?? false;
    final presetIdx = prefs.getInt('eqPreset') ?? 0;
    _eqPreset = EqPreset.values[presetIdx.clamp(0, EqPreset.values.length - 1)];
    await _player.setVolume(_volume);
    notifyListeners();
  }

  Future<void> _saveLibrary() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('library', _library.map((t) => jsonEncode({
      'id': t.id, 'uri': t.uri, 'title': t.title,
      'artist': t.artist, 'album': t.album, 'durationMs': t.durationMs,
    })).toList());
  }

  Future<void> _saveFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('favorites', _favorites.toList());
  }

  // ── Бібліотека ────────────────────────────────────────────────────
  Future<void> pickFiles() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.audio, allowMultiple: true);
    if (result == null) return;
    final picked = result.files
        .where((f) => f.path != null && f.path!.isNotEmpty)
        .map((f) => TrackModel(id: f.path!, uri: f.path!,
              title: f.name.replaceAll(RegExp(r'\.[^.]+$'), '')))
        .toList();
    final existing = _library.map((t) => t.uri).toSet();
    _library = [..._library, ...picked.where((t) => !existing.contains(t.uri))];
    await _saveLibrary();
    notifyListeners();
  }

  Future<void> removeFromLibrary(String id) async {
    _library = _library.where((t) => t.id != id).toList();
    await _saveLibrary();
    notifyListeners();
  }

  /// Сканує папку і додає всі аудіофайли
  Future<int> addFolder(String dirPath) async {
    const audioExts = {'.mp3', '.wav', '.flac', '.aac', '.ogg', '.m4a', '.opus', '.wma'};
    final dir = Directory(dirPath);
    if (!await dir.exists()) return 0;

    final existing = _library.map((t) => t.uri).toSet();
    final newTracks = <TrackModel>[];

    await for (final entity in dir.list(recursive: false)) {
      if (entity is File) {
        final ext = entity.path.split('.').last.toLowerCase();
        if (audioExts.contains('.$ext') && !existing.contains(entity.path)) {
          final name = entity.path.split('/').last.split('\\').last;
          newTracks.add(TrackModel(
            id: entity.path,
            uri: entity.path,
            title: name.replaceAll(RegExp(r'\.[^.]+$'), ''),
          ));
        }
      }
    }

    if (newTracks.isNotEmpty) {
      _library = [..._library, ...newTracks];
      await _saveLibrary();
      notifyListeners();
    }
    return newTracks.length;
  }

  // ── Відтворення ───────────────────────────────────────────────────
  Future<void> playFromLibrary(List<TrackModel> tracks, int index) async {
    _queue = List.from(tracks);
    _queueIndex = index;
    await _loadAndPlay(_queue[index]);
  }

  Future<void> _loadAndPlay(TrackModel track) async {
    _isLoading = true; notifyListeners();
    try {
      await _player.setFilePath(track.uri);
      await _player.setVolume(_volume);
      await _player.play();
    } catch (e) { debugPrint('Error: $e'); }
    _isLoading = false; notifyListeners();
  }

  Future<void> togglePlay() async =>
      _isPlaying ? await _player.pause() : await _player.play();

  Future<void> seek(double value) async =>
      _player.seek(Duration(milliseconds: (value * _duration.inMilliseconds).round()));

  Future<void> next() async {
    if (_queue.isEmpty) return;
    _queueIndex = _isShuffled
        ? (DateTime.now().millisecondsSinceEpoch % _queue.length).toInt()
        : (_queueIndex + 1) % _queue.length;
    await _loadAndPlay(_queue[_queueIndex]);
  }

  Future<void> prev() async {
    if (_queue.isEmpty) return;
    if (_position.inSeconds > 3) { await _player.seek(Duration.zero); return; }
    _queueIndex = (_queueIndex - 1 + _queue.length) % _queue.length;
    await _loadAndPlay(_queue[_queueIndex]);
  }

  // ── Гучність ──────────────────────────────────────────────────────
  Future<void> setVolume(double v) async {
    _volume = v.clamp(0.0, 1.0);
    await _player.setVolume(_volume);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('volume', _volume);
    notifyListeners();
  }

  // ── Улюблені ─────────────────────────────────────────────────────
  void toggleFavorite(String id) {
    _favorites.contains(id) ? _favorites.remove(id) : _favorites.add(id);
    _saveFavorites();
    notifyListeners();
  }

  // ── Shuffle / Repeat ──────────────────────────────────────────────
  void toggleShuffle() { _isShuffled = !_isShuffled; notifyListeners(); }
  void cycleRepeat() {
    _repeatMode = PlayerRepeatMode.values[(_repeatMode.index + 1) % PlayerRepeatMode.values.length];
    notifyListeners();
  }

  // ── Черга ─────────────────────────────────────────────────────────
  void addToQueue(TrackModel track) { _queue = [..._queue, track]; notifyListeners(); }
  void removeFromQueue(int index) {
    _queue = List.from(_queue)..removeAt(index);
    if (index < _queueIndex) _queueIndex--;
    if (_queue.isNotEmpty) _queueIndex = _queueIndex.clamp(0, _queue.length - 1);
    notifyListeners();
  }
  Future<void> playFromQueue(int index) async {
    _queueIndex = index;
    await _loadAndPlay(_queue[index]);
  }

  // ── Еквалайзер ───────────────────────────────────────────────────
  Future<void> setEqEnabled(bool enabled) async {
    _eqEnabled = enabled;
    await _equalizer.setEnabled(enabled);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('eqEnabled', enabled);
    notifyListeners();
  }

  /// Пресети: [gain у дБ для кожної смуги]
  /// just_audio повертає смуги від низьких до високих частот
  Future<void> applyEqPreset(EqPreset preset) async {
    _eqPreset = preset;
    if (preset == EqPreset.custom) { notifyListeners(); return; }

    final params = await _equalizer.parameters;
    final bands = params.bands;
    final n = bands.length;

    // Значення підсилення для 5 смуг (або менше)
    // [sub-bass, bass, mid, high-mid, treble]
    final presetGains = <EqPreset, List<double>>{
      EqPreset.flat:       [0, 0, 0, 0, 0],
      EqPreset.classical:  [-2, 0, 0, 2, 4],
      EqPreset.bassBost:   [6, 5, 0, -1, -2],
      EqPreset.electronic: [5, 3, -2, 2, 5],
      EqPreset.rock:       [4, 2, -2, 2, 4],
    };

    final gains = presetGains[preset] ?? List.filled(5, 0.0);
    for (int i = 0; i < n && i < gains.length; i++) {
      final minDb = params.minDecibels;
      final maxDb = params.maxDecibels;
      final gain = gains[i % gains.length].clamp(minDb, maxDb);
      await bands[i].setGain(gain);
    }

    if (!_eqEnabled) await setEqEnabled(true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('eqPreset', preset.index);
    notifyListeners();
  }

  Future<void> setBandGain(int bandIndex, double gainDb) async {
    _eqPreset = EqPreset.custom;
    final params = await _equalizer.parameters;
    if (bandIndex < params.bands.length) {
      await params.bands[bandIndex].setGain(gainDb);
    }
    notifyListeners();
  }

  @override
  void dispose() { _player.dispose(); super.dispose(); }
}
