import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/track_model.dart';
import '../models/playback_order.dart';

enum PlayerRepeatMode { none, one, all }
enum EqPreset { flat, classical, bassBost, electronic, rock, custom }

extension EqPresetExt on EqPreset {
  String get nameUa => const ['Плоский', 'Класика', 'Бас', 'Електро', 'Рок', 'Власний'][index];
  String get icon => const ['➖', '🎼', '🔊', '⚡', '🎸', '✦'][index];
}

class PlayerProvider extends ChangeNotifier {
  final AndroidEqualizer _equalizer = AndroidEqualizer();
  late final AudioPlayer _player;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  final PlaybackOrder _order = PlaybackOrder();
  static const _importer = MethodChannel('verba_player/import');
  late final Future<void> _ready;
  Future<void> _commands = Future<void>.value();
  Future<void> _eqCommands = Future<void>.value();
  bool _disposed = false;

  List<TrackModel> _library = [];
  List<TrackModel> _queue = [];
  int _queueIndex = -1;
  bool _loaded = false;
  bool _isShuffled = false;
  PlayerRepeatMode _repeatMode = PlayerRepeatMode.none;
  double _volume = 1.0;
  Set<String> _favorites = {};
  Map<String, List<String>> _playlists = {};
  EqPreset _eqPreset = EqPreset.flat;
  bool _eqEnabled = false;
  bool _eqReady = false;
  List<double> _customGains = [];
  Future<AndroidEqualizerParameters>? _eqParameters;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _isPlaying = false;
  bool _isLoading = false;
  bool _isImporting = false;
  String? _errorMessage;
  DateTime? _sleepDeadline;
  Timer? _sleepTimer;

  List<TrackModel> get library => List.unmodifiable(_library);
  List<TrackModel> get queue => List.unmodifiable(_queue);
  int get queueIndex => _queueIndex;
  TrackModel? get currentTrack =>
      _queueIndex >= 0 && _queueIndex < _queue.length ? _queue[_queueIndex] : null;
  bool get isPlaying => _isPlaying;
  bool get isLoading => _isLoading;
  bool get isImporting => _isImporting;
  bool get isShuffled => _isShuffled;
  PlayerRepeatMode get repeatMode => _repeatMode;
  double get volume => _volume;
  EqPreset get eqPreset => _eqPreset;
  bool get eqEnabled => _eqEnabled;
  bool get eqReady => _eqReady;
  Future<AndroidEqualizerParameters>? get equalizerParameters => _eqParameters;
  AndroidEqualizer get equalizer => _equalizer;
  Duration get position => _position;
  Duration get duration => _duration;
  String? get errorMessage => _errorMessage;
  double get progress => _duration.inMilliseconds > 0
      ? (_position.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0)
      : 0.0;
  bool isFavorite(String? id) => id != null && _favorites.contains(id);
  List<TrackModel> get favorites => _library.where((t) => _favorites.contains(t.id)).toList();
  List<String> get playlistNames => List.unmodifiable(_playlists.keys);
  List<TrackModel> playlistTracks(String name) {
    final byId = {for (final t in _library) t.id: t};
    return (_playlists[name] ?? []).where(byId.containsKey).map((id) => byId[id]!).toList();
  }
  Duration? get sleepRemaining {
    final deadline = _sleepDeadline;
    if (deadline == null) return null;
    final remaining = deadline.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  PlayerProvider() {
    _player = AudioPlayer(audioPipeline: AudioPipeline(androidAudioEffects: [_equalizer]));
    _subscriptions.add(_player.positionStream.listen((pos) {
      _position = pos; _notify();
    }));
    _subscriptions.add(_player.durationStream.listen((dur) {
      _duration = dur ?? Duration.zero; _notify();
    }));
    _subscriptions.add(_player.playerStateStream.listen((state) {
      _isPlaying = state.playing && state.processingState != ProcessingState.completed;
      _notify();
      if (state.processingState == ProcessingState.completed && _loaded && !_isLoading) {
        unawaited(_serial(_onFinished));
      }
    }));
    _ready = _loadSaved();
  }

  void _notify() { if (!_disposed) notifyListeners(); }
  void _error(String message, [Object? error]) {
    if (error != null) debugPrint('$message: $error');
    _errorMessage = message;
    _notify();
  }
  void dismissError() { _errorMessage = null; _notify(); }

  Future<void> _serial(Future<void> Function() operation) {
    _commands = _commands.then((_) async {
      await _ready;
      if (!_disposed) await operation();
    }).catchError((Object error, StackTrace stack) {
      _isLoading = false; _error('Не вдалося виконати дію з відтворенням.', error);
    });
    return _commands;
  }

  Future<void> _loadSaved() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final seen = <String>{};
      for (final row in prefs.getStringList('library') ?? <String>[]) {
        try {
          final m = jsonDecode(row) as Map<String, dynamic>;
          final track = TrackModel.fromJson(m);
          if (seen.add(track.id)) _library.add(track);
        } catch (e) { debugPrint('Skipped invalid library entry: $e'); }
      }
      _favorites = (prefs.getStringList('favorites') ?? []).toSet();
      try {
        final raw = jsonDecode(prefs.getString('playlists') ?? '{}') as Map<String, dynamic>;
        _playlists = raw.map((k, v) => MapEntry(k, (v as List).whereType<String>().toList()));
      } catch (e) { debugPrint('Skipped invalid playlist data: $e'); }
      _volume = (prefs.getDouble('volume') ?? 1.0).clamp(0.0, 1.0);
      _isShuffled = prefs.getBool('shuffle') ?? false;
      _repeatMode = PlayerRepeatMode.values[(prefs.getInt('repeat') ?? 0).clamp(0, PlayerRepeatMode.values.length - 1)];
      _eqEnabled = prefs.getBool('eqEnabled') ?? false;
      _eqPreset = EqPreset.values[(prefs.getInt('eqPreset') ?? 0).clamp(0, EqPreset.values.length - 1)];
      _customGains = (prefs.getStringList('eqGains') ?? []).map((s) => double.tryParse(s) ?? 0.0).toList();
      if (!_disposed) await _player.setVolume(_volume);
    } catch (e) { _error('Не вдалося завантажити збережені налаштування.', e); }
    _notify();
  }

  Future<void> _save(Future<void> Function(SharedPreferences) write) async {
    try { await write(await SharedPreferences.getInstance()); }
    catch (e) { _error('Не вдалося зберегти зміни.', e); }
  }
  Future<void> _saveLibrary() => _save((p) async {
    await p.setStringList('library', _library.map((t) => jsonEncode(t.toJson())).toList());
  });
  void _saveFavorites() => unawaited(_save((p) async {
    await p.setStringList('favorites', _favorites.toList());
  }));
  void _savePlaylists() => unawaited(_save((p) async {
    await p.setString('playlists', jsonEncode(_playlists));
  }));

  Future<int> pickFiles() => _import('files');
  Future<int> pickFolder() => _import('folder');
  Future<int> _import(String method) async {
    await _ready;
    if (_isImporting || _disposed) return 0;
    _isImporting = true; _notify();
    try {
      final response = await _importer.invokeMapMethod<String, dynamic>(method);
      if (response == null) return 0;
      final tracks = response['tracks'] as List<dynamic>? ?? [];
      final ids = _library.map((t) => t.id).toSet();
      int count = 0;
      for (final raw in tracks) {
        final track = TrackModel.fromJson(Map<String, dynamic>.from(raw as Map));
        if (ids.add(track.id)) { _library.add(track); count++; }
      }
      await _saveLibrary();
      final skipped = response['skipped'] as int? ?? 0;
      if (skipped > 0) _error('Не вдалося імпортувати файлів: $skipped. Перевірте доступ і вільне місце.');
      return count;
    } on PlatformException catch (e) {
      _error('Не вдалося імпортувати музику: ${e.message ?? "помилка доступу"}');
      return 0;
    } catch (e) {
      _error('Не вдалося імпортувати музику.', e); return 0;
    } finally { _isImporting = false; _notify(); }
  }

  Future<void> removeFromLibrary(String id) async {
    await _ready;
    final removed = _library.where((t) => t.id == id).toList();
    _library.removeWhere((t) => t.id == id);
    _favorites.remove(id);
    for (final ids in _playlists.values) { ids.removeWhere((v) => v == id); }
    _saveFavorites(); _savePlaylists(); await _saveLibrary(); _notify();
    await _serial(() async {
      final wasCurrent = currentTrack?.id == id;
      final before = _queue.take(_queueIndex < 0 ? 0 : _queueIndex).where((t) => t.id != id).length;
      _queue.removeWhere((t) => t.id == id);
      if (_queue.isEmpty) { await _clearPlayback(); }
      else if (wasCurrent) {
        _queueIndex = before.clamp(0, _queue.length - 1);
        await _loadTrack(autoplay: false);
      } else {
        _queueIndex = before.clamp(0, _queue.length - 1);
      }
      _resetOrder(); _notify();
    });
    for (final track in removed) {
      if (!_library.any((t) => t.uri == track.uri)) {
        try { await _importer.invokeMethod<void>('deleteCopy', {'path': track.uri}); }
        catch (e) { debugPrint('Could not remove imported copy: $e'); }
      }
    }
  }

  bool createPlaylist(String rawName) {
    final name = rawName.trim();
    if (name.isEmpty || _playlists.keys.any((k) => k.toLowerCase() == name.toLowerCase())) return false;
    _playlists[name] = []; _savePlaylists(); _notify(); return true;
  }
  void deletePlaylist(String name) {
    _playlists.remove(name); _savePlaylists(); _notify();
  }
  void addToPlaylist(String name, String id) {
    final ids = _playlists[name];
    if (ids != null && !ids.contains(id) && _library.any((t) => t.id == id)) {
      ids.add(id); _savePlaylists(); _notify();
    }
  }
  void removeFromPlaylist(String name, String id) {
    _playlists[name]?.remove(id); _savePlaylists(); _notify();
  }

  void _resetOrder() => _order.reset(_queue.length, _queueIndex);

  Future<void> playFromLibrary(List<TrackModel> tracks, int index) {
    final snapshot = List<TrackModel>.of(tracks);
    return _serial(() async {
      if (index < 0 || index >= snapshot.length) return;
      _queue = snapshot; _queueIndex = index; _resetOrder();
      await _loadTrack();
    });
  }

  // play() resolves when the audio stops, not when playback begins.
  // Never await it in the loading operation.
  void _startPlaying() {
    unawaited(_player.play().catchError((Object e, StackTrace stack) {
      _error('Не вдалося відтворити трек.', e);
    }));
  }

  Future<void> _loadTrack({bool autoplay = true}) async {
    final track = currentTrack;
    if (track == null) return;
    _loaded = false; _isLoading = true; _errorMessage = null;
    _position = Duration.zero; _duration = Duration.zero; _notify();
    try {
      await _player.pause();
      final uri = Uri.tryParse(track.uri);
      final dur = uri != null && uri.hasScheme && !RegExp(r'^[A-Za-z]:[\\/]').hasMatch(track.uri)
          ? await _player.setAudioSource(AudioSource.uri(uri))
          : await _player.setFilePath(track.uri);
      _loaded = true;
      if (dur != null) _duration = dur;
      await _player.setVolume(_volume);
      if (!_eqReady) {
        _eqReady = true;
        _eqParameters = _equalizer.parameters;
        unawaited(_eqParameters!.then<void>((_) {}).catchError((Object e, StackTrace stack) {
          debugPrint('Equalizer unavailable: $e');
        }));
        if (_eqEnabled) unawaited(_applyStoredEq());
      }
      if (autoplay && !_disposed) _startPlaying();
    } catch (e) {
      _loaded = false;
      _error('Не вдалося відкрити «${track.displayTitle}». Спробуйте імпортувати файл повторно.', e);
      try { await _player.stop(); } catch (_) {}
    } finally { _isLoading = false; _notify(); }
  }

  Future<void> _onFinished() async {
    if (!_loaded || _player.processingState != ProcessingState.completed) return;
    if (_repeatMode == PlayerRepeatMode.one) {
      await _player.seek(Duration.zero);
      _startPlaying();
      return;
    }
    final next = _order.next(_queue.length, _queueIndex,
      shuffle: _isShuffled, wrap: _repeatMode == PlayerRepeatMode.all);
    if (next == null) {
      await _player.pause(); _isPlaying = false; _notify();
    } else { _queueIndex = next; await _loadTrack(); }
  }

  Future<void> togglePlay() => _serial(() async {
    if (currentTrack == null) {
      if (_queue.isEmpty && _library.isNotEmpty) { _queue = List.of(_library); _queueIndex = 0; _resetOrder(); }
      else if (_queue.isNotEmpty) { _queueIndex = 0; _resetOrder(); }
      else { return; }
    }
    if (!_loaded) { await _loadTrack(); return; }
    if (_isPlaying) { await _player.pause(); }
    else {
      if (_player.processingState == ProcessingState.completed || (_duration > Duration.zero && _position >= _duration)) {
        await _player.seek(Duration.zero);
      }
      _startPlaying();
    }
    _notify();
  });

  Future<void> seek(double value) async {
    if (!_loaded || _isLoading || _duration <= Duration.zero) return;
    try { await _player.seek(Duration(milliseconds: (value.clamp(0.0, 1.0) * _duration.inMilliseconds).round())); }
    catch (e) { _error('Не вдалося перейти до цієї позиції.', e); }
  }
  Future<void> next() => _serial(() async {
    final target = _order.next(_queue.length, _queueIndex, shuffle: _isShuffled, wrap: true);
    if (target != null) { _queueIndex = target; await _loadTrack(); }
  });
  Future<void> prev() => _serial(() async {
    if (_queueIndex < 0) return;
    if (_loaded && _position.inSeconds > 3) { await _player.seek(Duration.zero); return; }
    final target = _order.previous(_queue.length, _queueIndex, shuffle: _isShuffled);
    if (target != null) { _queueIndex = target; await _loadTrack(); }
  });
  Future<void> _clearPlayback() async {
    _loaded = false; _queueIndex = -1; _position = Duration.zero; _duration = Duration.zero;
    await _player.stop(); _isPlaying = false;
  }
  void addToQueue(TrackModel track) {
    _queue.add(track);
    if (_queueIndex < 0) _queueIndex = 0;
    _resetOrder(); _notify();
  }
  Future<void> removeFromQueue(int index) => _serial(() async {
    if (index < 0 || index >= _queue.length) return;
    final wasCurrent = index == _queueIndex;
    final playing = _isPlaying;
    _queue.removeAt(index);
    if (_queue.isEmpty) { await _clearPlayback(); }
    else if (wasCurrent) {
      _queueIndex = index.clamp(0, _queue.length - 1);
      await _loadTrack(autoplay: playing);
    } else if (index < _queueIndex) { _queueIndex--; }
    _resetOrder(); _notify();
  });
  Future<void> playFromQueue(int index) => _serial(() async {
    if (index < 0 || index >= _queue.length) return;
    _queueIndex = index; _resetOrder(); await _loadTrack();
  });
  Future<void> reorderQueue(int from, int to) => _serial(() async {
    if (from < 0 || from >= _queue.length || to < 0 || to > _queue.length) return;
    if (to > from) to--;
    final item = _queue.removeAt(from);
    _queue.insert(to, item);
    if (_queueIndex == from) _queueIndex = to;
    else if (from < _queueIndex && to >= _queueIndex) _queueIndex--;
    else if (from > _queueIndex && to <= _queueIndex) _queueIndex++;
    _resetOrder(); _notify();
  });

  Future<void> setVolume(double value) async {
    _volume = value.clamp(0.0, 1.0); _notify();
    try { await _player.setVolume(_volume); }
    catch (e) { _error('Не вдалося встановити гучність.', e); }
    await _save((prefs) async { await prefs.setDouble('volume', _volume); });
  }
  void toggleFavorite(String id) {
    _favorites.contains(id) ? _favorites.remove(id) : _favorites.add(id);
    _saveFavorites(); _notify();
  }
  void toggleShuffle() {
    _isShuffled = !_isShuffled; _resetOrder(); _notify();
    unawaited(_save((p) async { await p.setBool('shuffle', _isShuffled); }));
  }
  void cycleRepeat() {
    _repeatMode = PlayerRepeatMode.values[(_repeatMode.index + 1) % PlayerRepeatMode.values.length];
    _notify(); unawaited(_save((p) async { await p.setInt('repeat', _repeatMode.index); }));
  }

  void setSleepTimer(Duration? duration) {
    _sleepTimer?.cancel(); _sleepTimer = null; _sleepDeadline = null;
    if (duration != null && duration > Duration.zero) {
      _sleepDeadline = DateTime.now().add(duration);
      _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (sleepRemaining == Duration.zero) {
          timer.cancel(); _sleepTimer = null; _sleepDeadline = null;
          unawaited(_serial(() async { await _player.pause(); _notify(); }));
        }
        _notify();
      });
    }
    _notify();
  }

  static const _gains = <EqPreset, List<double>>{
    EqPreset.flat: [0, 0, 0, 0, 0], EqPreset.classical: [-2, 0, 0, 2, 4],
    EqPreset.bassBost: [6, 5, 0, -1, -2], EqPreset.electronic: [5, 3, -2, 2, 5],
    EqPreset.rock: [4, 2, -2, 2, 4]
  };
  Future<void> _eqSerial(Future<void> Function() action) {
    _eqCommands = _eqCommands.then((_) async {
      if (!_disposed && _eqReady) await action();
    }).catchError((Object e, StackTrace stack) {
      _error('Еквалайзер недоступний на цьому пристрої.', e);
    });
    return _eqCommands;
  }
  Future<void> _applyStoredEq() => _eqSerial(() async {
    final params = await _eqParameters!;
    final bands = params.bands;
    final gains = _eqPreset == EqPreset.custom ? _customGains : _gains[_eqPreset]!;
    if (gains.isNotEmpty) {
      for (int i = 0; i < bands.length; i++) {
        final source = bands.length <= 1 ? 0 : (i * (gains.length - 1) / (bands.length - 1)).round();
        await bands[i].setGain(gains[source].clamp(params.minDecibels, params.maxDecibels));
      }
    }
    await _equalizer.setEnabled(_eqEnabled);
  });
  Future<void> _saveEq() => _save((p) async {
    await p.setBool('eqEnabled', _eqEnabled);
    await p.setInt('eqPreset', _eqPreset.index);
    await p.setStringList('eqGains', _customGains.map((g) => g.toString()).toList());
  });
  Future<void> setEqEnabled(bool enabled) async {
    _eqEnabled = enabled; _notify(); await _saveEq(); await _applyStoredEq();
  }
  Future<void> applyEqPreset(EqPreset preset) async {
    _eqPreset = preset; _eqEnabled = true; _notify();
    await _saveEq(); await _applyStoredEq();
  }
  Future<void> setBandGain(int bandIndex, double gainDb) => _eqSerial(() async {
    final params = await _eqParameters!;
    if (bandIndex < 0 || bandIndex >= params.bands.length) return;
    final gain = gainDb.clamp(params.minDecibels, params.maxDecibels);
    final values = params.bands.map((b) => b.gain).toList();
    values[bandIndex] = gain;
    await params.bands[bandIndex].setGain(gain);
    _eqPreset = EqPreset.custom; _customGains = values;
    await _saveEq(); _notify();
  });

  @override
  void dispose() {
    _disposed = true;
    _sleepTimer?.cancel();
    for (final subscription in _subscriptions) { unawaited(subscription.cancel()); }
    unawaited(_player.dispose());
    super.dispose();
  }
}
