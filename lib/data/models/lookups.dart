import '../../core/utils/json_utils.dart';
import 'media_type.dart';

class ShareType {
  const ShareType(
      {required this.id, required this.slug, required this.label});

  final int id;
  final String slug;
  final String label;

  factory ShareType.fromJson(Map<String, dynamic> j) => ShareType(
        id: asInt(j['id']),
        slug: j['slug'] as String,
        label: j['label'] as String,
      );
}

class MoodType {
  const MoodType({
    required this.id,
    required this.mediaType,
    required this.slug,
    required this.label,
  });

  final int id;
  final MediaType mediaType;
  final String slug;
  final String label;

  factory MoodType.fromJson(Map<String, dynamic> j) => MoodType(
        id: asInt(j['id']),
        mediaType: MediaType.parse(j['media_type']),
        slug: j['slug'] as String,
        label: j['label'] as String,
      );
}

enum ListType {
  favorite('favorite', 'Favoriler'),
  watched('watched', 'İzledim'),
  watchlist('watchlist', 'İzleyeceğim');

  const ListType(this.slug, this.label);

  final String slug;
  final String label;

  static ListType? fromSlug(String slug) {
    for (final t in ListType.values) {
      if (t.slug == slug) return t;
    }
    return null;
  }
}