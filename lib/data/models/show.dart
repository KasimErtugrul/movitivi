import '../../core/utils/json_utils.dart';
import 'genre.dart';
import 'media_summary.dart';
import 'media_type.dart';

class Show {
  const Show({
    required this.id,
    required this.name,
    this.originalLanguage,
    this.overview,
    this.posterPath,
    this.backdropPath,
    this.firstAirDate,
    this.voteAverage,
    this.numberOfSeasons,
    this.tagline,
    this.genres = const [],
  });

  final int id;
  final String name;
  final String? originalLanguage;
  final String? overview;
  final String? posterPath;
  final String? backdropPath;
  final DateTime? firstAirDate;

  final double? voteAverage;
  final int? numberOfSeasons;
  final String? tagline;
  final List<Genre> genres;

  factory Show.fromJson(Map<String, dynamic> j) => Show(
        id: asInt(j['id']),
        name: (j['name'] as String?) ?? '',
        originalLanguage: asStringOrNull(j['original_language']),
        overview: asStringOrNull(j['overview']),
        posterPath: asStringOrNull(j['poster_path']),
        backdropPath: asStringOrNull(j['backdrop_path']),
        firstAirDate: parseDate(j['first_air_date']),
        voteAverage: asDoubleOrNull(j['vote_average']),
        numberOfSeasons: asIntOrNull(j['number_of_seasons']),
        tagline: asStringOrNull(j['tagline']),
        genres: ((j['genres'] as List?) ?? const [])
            .map((g) => Genre.fromJson(asMap(g)))
            .toList(),
      );

  Map<String, dynamic> toDb() => {
        'id': id,
        'name': name,
        'original_language': originalLanguage,
        'overview': overview,
        'poster_path': posterPath,
        'backdrop_path': backdropPath,
        'first_air_date': dateToDb(firstAirDate),
      };

  Show copyWith({String? overview}) => Show(
        id: id,
        name: name,
        originalLanguage: originalLanguage,
        overview: overview ?? this.overview,
        posterPath: posterPath,
        backdropPath: backdropPath,
        firstAirDate: firstAirDate,
        voteAverage: voteAverage,
        numberOfSeasons: numberOfSeasons,
        tagline: tagline,
        genres: genres,
      );

  MediaSummary toSummary() => MediaSummary(
        mediaType: MediaType.tv,
        id: id,
        title: name,
        imagePath: posterPath,
        subtitle: firstAirDate?.year.toString(),
        overview: overview,
      );
}