import '../../core/errors/app_exception.dart';
import 'base_repository.dart';

class AccountRepository extends BaseRepository {
  AccountRepository(super.db);

  static const _tables = <(String, String)>[
    ('users', 'id'),
    ('user_private', 'user_id'),
    ('user_privacy_settings', 'user_id'),
    ('user_consents', 'user_id'),
    ('shares', 'user_id'),
    ('share_comments', 'user_id'),
    ('share_agreements', 'user_id'),
    ('comment_likes', 'user_id'),
    ('follows', 'follower_id'),
    ('user_film_lists', 'user_id'),
    ('user_show_lists', 'user_id'),
    ('user_person_lists', 'user_id'),
  ];

  Future<Map<String, dynamic>> exportMyData() => guard(() async {
        final id = requireUid;
        final out = <String, dynamic>{
          'exported_at': DateTime.now().toUtc().toIso8601String(),
        };
        for (final (table, column) in _tables) {
          out[table] = await db.from(table).select().eq(column, id);
        }
        return out;
      });
}