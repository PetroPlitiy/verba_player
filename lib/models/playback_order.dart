import 'dart:math';

/// A shuffled cycle visits every remaining track once. Previous follows actual
/// listening history; normal playback only wraps automatically in repeat-all.
class PlaybackOrder {
  PlaybackOrder({Random? random}) : _random = random ?? Random();
  final Random _random;
  final List<int> _remaining = [];
  final List<int> _history = [];

  void reset(int length, int current) {
    _history.clear();
    _remaining
      ..clear()
      ..addAll(List.generate(length, (i) => i).where((i) => i != current))
      ..shuffle(_random);
  }

  int? next(int length, int current, {
    required bool shuffle,
    required bool wrap,
  }) {
    if (length == 0) return null;
    if (!shuffle) {
      if (current + 1 < length) return current + 1;
      return wrap ? 0 : null;
    }
    if (_remaining.isEmpty) {
      if (!wrap) return null;
      _remaining.addAll(List.generate(length, (i) => i).where((i) => i != current));
      _remaining.shuffle(_random);
      if (_remaining.isEmpty) return current;
    }
    final next = _remaining.removeLast();
    _history.add(current);
    return next;
  }

  int? previous(int length, int current, {required bool shuffle}) {
    if (length == 0) return null;
    if (shuffle && _history.isNotEmpty) {
      _remaining.remove(current);
      _remaining.add(current);
      return _history.removeLast();
    }
    return shuffle ? current : (current - 1 + length) % length;
  }
}
