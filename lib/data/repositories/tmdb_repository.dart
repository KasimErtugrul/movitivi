import '../../core/services/tmdb_client.dart';
import '../models/cast_member.dart';
import '../models/film.dart';
import '../models/media_summary.dart';
import '../models/media_type.dart';
import '../models/person.dart';
import '../models/show.dart';

class TmdbRepository {
  TmdbRepository(this._client);

  final TmdbClient _client;

  Future<List<MediaSummary>> searchMulti(String query, {int page = 1}) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final data = await _client.get(
      '/search/multi',
      query: {'query': q, 'page': page, 'include_adult': false},
    );
    return _summaries(data['results']);
  }

  Future<Film> getFilm(int id) async {
    final film = Film.fromJson(await _client.get('/movie/$id'));
    if (film.overview != null) return film;
    final en = await _englishField('/movie/$id', 'overview');
    return en == null ? film : film.copyWith(overview: en);
  }

  Future<Show> getShow(int id) async {
    final show = Show.fromJson(await _client.get('/tv/$id'));
    if (show.overview != null) return show;
    final en = await _englishField('/tv/$id', 'overview');
    return en == null ? show : show.copyWith(overview: en);
  }

  Future<Person> getPerson(int id) async {
    final person = Person.fromJson(await _client.get('/person/$id'));
    if (person.biography != null) return person;
    final en = await _englishField('/person/$id', 'biography');
    return en == null ? person : person.copyWith(biography: en);
  }

  Future<List<CastMember>> getCast(
    MediaType type,
    int id, {
    int limit = 15,
  }) async {
    assert(type != MediaType.person);
    final data = await _client.get('/${type.value}/$id/credits');
    final cast = (data['cast'] as List?) ?? const [];
    return cast
        .take(limit)
        .map((c) => CastMember.fromTmdb((c as Map).cast<String, dynamic>()))
        .toList();
  }

  Future<List<MediaSummary>> getPersonCredits(
    int personId, {
    int limit = 20,
  }) async {
    final data = await _client.get('/person/$personId/combined_credits');
    final cast =
        ((data['cast'] as List?) ?? const [])
            .map((c) => (c as Map).cast<String, dynamic>())
            .toList()
          ..sort(
            (a, b) => ((b['popularity'] as num?) ?? 0).compareTo(
              (a['popularity'] as num?) ?? 0,
            ),
          );

    final seen = <MediaSummary>{};
    for (final c in cast) {
      final s = MediaSummary.fromTmdb(c);
      if (s != null) seen.add(s);
      if (seen.length >= limit) break;
    }
    return seen.toList();
  }

  Future<String?> getTrailerKey(MediaType type, int id) async {
    assert(type != MediaType.person);
    final data = await _client.get(
      '/${type.value}/$id/videos',
      query: {'language': 'en-US'},
    );
    final results = ((data['results'] as List?) ?? const [])
        .map((v) => (v as Map).cast<String, dynamic>())
        .where((v) => v['site'] == 'YouTube')
        .toList();
    final trailers = results.where((v) => v['type'] == 'Trailer');
    final pick = trailers.isNotEmpty ? trailers.first : null;
    return (pick ?? (results.isNotEmpty ? results.first : null))?['key']
        as String?;
  }

  Future<List<MediaSummary>> discover(
    MediaType type, {
    int page = 1,
    int? minVotes,
    int? maxVotes,
    String sortBy = 'popularity.desc',
    Map<String, dynamic>? extra,
  }) async {
    if (type == MediaType.person) {
      throw ArgumentError(
        'discover kişiler için kullanılamaz, popularPeople kullan.',
      );
    }
    final data = await _client.get(
      '/discover/${type.value}',
      query: {
        'page': page,
        'sort_by': sortBy,
        'include_adult': false,
        if (minVotes != null) 'vote_count.gte': minVotes,
        if (maxVotes != null) 'vote_count.lte': maxVotes,
        ...?extra,
      },
    );
    return _summaries(data['results'], type: type);
  }

  Future<List<MediaSummary>> popularPeople({int page = 1}) async {
    final data = await _client.get('/person/popular', query: {'page': page});
    return _summaries(data['results'], type: MediaType.person);
  }

  List<MediaSummary> _summaries(Object? results, {MediaType? type}) {
    final out = <MediaSummary>[];
    for (final r in (results as List?) ?? const []) {
      final s = MediaSummary.fromTmdb(
        (r as Map).cast<String, dynamic>(),
        type: type,
      );
      if (s != null) out.add(s);
    }
    return out;
  }

  Future<String?> _englishField(String path, String field) async {
    try {
      final data = await _client.get(path, query: {'language': 'en-US'});
      final v = data[field];
      return (v is String && v.trim().isNotEmpty) ? v : null;
    } catch (_) {
      return null;
    }
  }
}
