import '../../core/utils/json_utils.dart';
import 'genre.dart';
import 'media_summary.dart';
import 'media_type.dart';

class Film {
  const Film({
    required this.id,
    required this.title,
    this.originalLanguage,
    this.overview,
    this.posterPath,
    this.releaseDate,
    this.backdropPath,
    this.runtime,
    this.voteAverage,
    this.tagline,
    this.genres = const [],
  });

  final int id;
  final String title;
  final String? originalLanguage;
  final String? overview;
  final String? posterPath;
  final DateTime? releaseDate;

  final String? backdropPath;
  final int? runtime;
  final double? voteAverage;
  final String? tagline;
  final List<Genre> genres;

  factory Film.fromJson(Map<String, dynamic> j) => Film(
        id: asInt(j['id']),
        title: (j['title'] as String?) ?? '',
        originalLanguage: asStringOrNull(j['original_language']),
        overview: asStringOrNull(j['overview']),
        posterPath: asStringOrNull(j['poster_path']),
        releaseDate: parseDate(j['release_date']),
        backdropPath: asStringOrNull(j['backdrop_path']),
        runtime: asIntOrNull(j['runtime']),
        voteAverage: asDoubleOrNull(j['vote_average']),
        tagline: asStringOrNull(j['tagline']),
        genres: ((j['genres'] as List?) ?? const [])
            .map((g) => Genre.fromJson(asMap(g)))
            .toList(),
      );

  Map<String, dynamic> toDb() => {
        'id': id,
        'title': title,
        'original_language': originalLanguage,
        'overview': overview,
        'poster_path': posterPath,
        'release_date': dateToDb(releaseDate),
      };

  Film copyWith({String? overview}) => Film(
        id: id,
        title: title,
        originalLanguage: originalLanguage,
        overview: overview ?? this.overview,
        posterPath: posterPath,
        releaseDate: releaseDate,
        backdropPath: backdropPath,
        runtime: runtime,
        voteAverage: voteAverage,
        tagline: tagline,
        genres: genres,
      );

  MediaSummary toSummary() => MediaSummary(
        mediaType: MediaType.movie,
        id: id,
        title: title,
        imagePath: posterPath,
        subtitle: releaseDate?.year.toString(),
        overview: overview,
      );
}