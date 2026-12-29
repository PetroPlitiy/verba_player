import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:verba_player/models/playback_order.dart';
import 'package:verba_player/models/track_model.dart';

void main() {
  test('track metadata round-trips and tolerates no duration', () {
    const track = TrackModel(id: 'id', uri: '/music/a.mp3', title: 'Example', artist: 'Artist');
    final copy = TrackModel.fromJson(track.toJson());
    expect(copy.displayTitle, 'Example');
    expect(copy.displayArtist, 'Artist');
    expect(copy.formattedDuration, '');
  });
  test('duration and unknown metadata display safely', () {
    const track = TrackModel(id: 'id', uri: '/a', title: '', durationMs: 65000);
    expect(track.displayTitle, 'Невідомий трек');
    expect(track.formattedDuration, '1:05');
  });
  test('normal queue ends without repeat and wraps only on request', () {
    final order = PlaybackOrder();
    expect(order.next(3, 1, shuffle: false, wrap: false), 2);
    expect(order.next(3, 2, shuffle: false, wrap: false), isNull);
    expect(order.next(3, 2, shuffle: false, wrap: true), 0);
    expect(order.next(0, -1, shuffle: false, wrap: true), isNull);
  });
  test('shuffle visits each track once before completing', () {
    final order = PlaybackOrder(random: Random(42));
    order.reset(8, 3);
    final visited = <int>{3};
    var current = 3;
    for (var i = 0; i < 7; i++) {
      final next = order.next(8, current, shuffle: true, wrap: false)!;
      expect(visited.add(next), isTrue);
      current = next;
    }
    expect(visited.length, 8);
    expect(order.next(8, current, shuffle: true, wrap: false), isNull);
    expect(order.next(8, current, shuffle: true, wrap: true), isNot(current));
  });
  test('shuffle previous follows listening history', () {
    final order = PlaybackOrder(random: Random(1))..reset(4, 0);
    final next = order.next(4, 0, shuffle: true, wrap: false)!;
    expect(order.previous(4, next, shuffle: true), 0);
    expect(order.next(4, 0, shuffle: true, wrap: false), next);
  });
}
