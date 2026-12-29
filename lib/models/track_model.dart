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

  factory TrackModel.fromJson(Map<String, dynamic> json) => TrackModel(
    id: json['id'] as String,
    uri: json['uri'] as String,
    title: json['title'] as String,
    artist: json['artist'] as String?,
    album: json['album'] as String?,
    durationMs: (json['durationMs'] as num?)?.toInt(),
  );

  Map<String, dynamic> toJson() => {
    'id': id, 'uri': uri, 'title': title, 'artist': artist,
    'album': album, 'durationMs': durationMs,
  };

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
