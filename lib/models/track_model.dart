class TrackModel {
  final String id;
  final String uri;
  final String title;
  final String? artist;
  final String? album;
  final int? durationMs;

  const TrackModel({
    required this.id,
    required this.uri,
    required this.title,
    this.artist,
    this.album,
    this.durationMs,
  });

  String get displayTitle => title.isNotEmpty ? title : 'Невідомий трек';
  String get displayArtist => (artist != null && artist!.isNotEmpty) ? artist! : 'Невідомий виконавець';

  String get formattedDuration {
    if (durationMs == null) return '';
    final s = durationMs! ~/ 1000;
    final m = s ~/ 60;
    final sec = s % 60;
    return '$m:${sec.toString().padLeft(2, '0')}';
  }
}
