import '../../core/errors/app_exception.dart';
import '../models/film.dart';
import '../models/lookups.dart';
import '../models/media_summary.dart';
import '../models/media_type.dart';
import '../models/person.dart';
import '../models/show.dart';
import 'base_repository.dart';
import 'lookup_repository.dart';
import 'media_cache_repository.dart';

class ListRepository extends BaseRepository {
  ListRepository(super.db, this._lookups, this._cache);

  final LookupRepository _lookups;
  final MediaCacheRepository _cache;

  Future<void> add(ListType list, MediaType type, int itemId) =>
      guard(() async {
        await _lookups.ensureLoaded();
        await _cache.ensureCached(type, itemId);
        final (table, column, _) = _spec(type);
        await db
            .from(table)
            .upsert(
              {
                'user_id': requireUid,
                column: itemId,
                'list_type_id': _lookups.listTypeId(list),
              },
              onConflict: 'user_id,$column,list_type_id',
              ignoreDuplicates: true,
            );
      });

  Future<void> remove(ListType list, MediaType type, int itemId) =>
      guard(() async {
        await _lookups.ensureLoaded();
        final (table, column, _) = _spec(type);
        await db
            .from(table)
            .delete()
            .eq('user_id', requireUid)
            .eq(column, itemId)
            .eq('list_type_id', _lookups.listTypeId(list));
      });

  Future<Set<ListType>> membership(MediaType type, int itemId) =>
      guard(() async {
        if (uid == null) return <ListType>{};
        await _lookups.ensureLoaded();
        final (table, column, _) = _spec(type);
        final rows = await db
            .from(table)
            .select('list_type_id')
            .eq('user_id', requireUid)
            .eq(column, itemId);
        return {
          for (final r in rows)
            if (_lookups.listTypeFromId((r['list_type_id'] as num).toInt()) !=
                null)
              _lookups.listTypeFromId((r['list_type_id'] as num).toInt())!,
        };
      });

  Future<List<MediaSummary>> fetchList({
    required ListType list,
    required MediaType type,
    String? userId,
    int page = 0,
    int size = 30,
  }) => guard(() async {
    await _lookups.ensureLoaded();
    final (table, _, embed) = _spec(type);
    final (from, to) = range(page, size);

    final rows = await db
        .from(table)
        .select('created_at, $embed')
        .eq('user_id', userId ?? requireUid)
        .eq('list_type_id', _lookups.listTypeId(list))
        .order('created_at', ascending: false)
        .range(from, to);

    final key = embed.split('(').first;
    final out = <MediaSummary>[];
    for (final r in rows) {
      final item = r[key];
      if (item is! Map) continue;
      final json = item.cast<String, dynamic>();
      out.add(switch (type) {
        MediaType.movie => Film.fromJson(json).toSummary(),
        MediaType.tv => Show.fromJson(json).toSummary(),
        MediaType.person => Person.fromJson(json).toSummary(),
      });
    }
    return out;
  });

  (String table, String column, String embed) _spec(MediaType type) =>
      switch (type) {
        MediaType.movie => (
          'user_film_lists',
          'film_id',
          'films(id, title, poster_path, release_date, overview)',
        ),
        MediaType.tv => (
          'user_show_lists',
          'show_id',
          'shows(id, name, poster_path, first_air_date, overview)',
        ),
        MediaType.person => (
          'user_person_lists',
          'person_id',
          'people(id, name, profile_path, known_for_department)',
        ),
      };
}
