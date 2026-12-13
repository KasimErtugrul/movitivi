import '../../core/utils/json_utils.dart';
import 'media_type.dart';

class MediaSummary {
  const MediaSummary({
    required this.mediaType,
    required this.id,
    required this.title,
    this.imagePath,
    this.subtitle,
    this.overview,
  });

  final MediaType mediaType;
  final int id;
  final String title;
  final String? imagePath;
  final String? subtitle;
  final String? overview;

  static MediaSummary? fromTmdb(Map<String, dynamic> j, {MediaType? type}) {
    final t = type ?? MediaType.tryParse(j['media_type']);
    if (t == null) return null;

    final id = asIntOrNull(j['id']);
    if (id == null) return null;

    switch (t) {
      case MediaType.movie:
        return MediaSummary(
          mediaType: t,
          id: id,
          title: (j['title'] as String?) ?? '',
          imagePath: asStringOrNull(j['poster_path']),
          subtitle: _year(j['release_date']),
          overview: asStringOrNull(j['overview']),
        );
      case MediaType.tv:
        return MediaSummary(
          mediaType: t,
          id: id,
          title: (j['name'] as String?) ?? '',
          imagePath: asStringOrNull(j['poster_path']),
          subtitle: _year(j['first_air_date']),
          overview: asStringOrNull(j['overview']),
        );
      case MediaType.person:
        return MediaSummary(
          mediaType: t,
          id: id,
          title: (j['name'] as String?) ?? '',
          imagePath: asStringOrNull(j['profile_path']),
          subtitle: asStringOrNull(j['known_for_department']),
        );
    }
  }

  static String? _year(Object? date) => parseDate(date)?.year.toString();

  @override
  bool operator ==(Object other) =>
      other is MediaSummary && other.mediaType == mediaType && other.id == id;

  @override
  int get hashCode => Object.hash(mediaType, id);
}
