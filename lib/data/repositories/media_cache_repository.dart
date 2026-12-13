import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors/app_exception.dart';
import '../models/film.dart';
import '../models/genre.dart';
import '../models/media_type.dart';
import '../models/person.dart';
import '../models/show.dart';
import 'base_repository.dart';
import 'tmdb_repository.dart';

class MediaCacheRepository extends BaseRepository {
  MediaCacheRepository(super.db, this._tmdb);

  final TmdbRepository _tmdb;

  Future<void> ensureCached(MediaType type, int id) => guard(() async {
        switch (type) {
          case MediaType.movie:
            if (!await _exists('films', id)) {
              await cacheFilm(await _tmdb.getFilm(id));
            }
            break;
          case MediaType.tv:
            if (!await _exists('shows', id)) {
              await cacheShow(await _tmdb.getShow(id));
            }
            break;
          case MediaType.person:
            if (!await _exists('people', id)) {
              await cachePerson(await _tmdb.getPerson(id));
            }
            break;
        }
      });

  Future<void> cacheFilm(Film film) => guard(() async {
        await db
            .from('films')
            .upsert(film.toDb(), onConflict: 'id', ignoreDuplicates: true);
        await _linkGenres('film_genres', 'film_id', film.id, film.genres);
      });

  Future<void> cacheShow(Show show) => guard(() async {
        await db
            .from('shows')
            .upsert(show.toDb(), onConflict: 'id', ignoreDuplicates: true);
        await _linkGenres('show_genres', 'show_id', show.id, show.genres);
      });

  Future<void> cachePerson(Person person) => guard(() async {
        await db
            .from('people')
            .upsert(person.toDb(), onConflict: 'id', ignoreDuplicates: true);
      });

  Future<bool> _exists(String table, int id) async {
    final row = await db.from(table).select('id').eq('id', id).maybeSingle();
    return row != null;
  }

  Future<void> _linkGenres(
    String table,
    String ownerColumn,
    int ownerId,
    List<Genre> genres,
  ) async {
    if (genres.isEmpty) return;
    try {
      await db.from(table).upsert(
        [
          for (final g in genres) {ownerColumn: ownerId, 'genre_id': g.id},
        ],
        onConflict: '$ownerColumn,genre_id',
        ignoreDuplicates: true,
      );
    } on PostgrestException {
      // genres tablosu seed edilmemişse sessizce geç.
    }
  }
}