import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors/app_exception.dart';
import '../models/profiles.dart';
import 'base_repository.dart';

class FollowRepository extends BaseRepository {
  FollowRepository(super.db);

  /// Takip kaydı. Tabloda UPDATE politikası yoktur; zaten takip ediliyorsa
  /// 23505 sessizce yutulur (istenen durum zaten gerçekleşmiş).
  Future<void> follow(String userId) => guard(() async {
    if (userId == requireUid) {
      throw const ValidationException(message: 'Kendini takip edemezsin.');
    }
    try {
      await db.from('follows').insert({
        'follower_id': requireUid,
        'following_id': userId,
      });
    } on PostgrestException catch (e) {
      if (e.code != '23505') rethrow;
    }
  });

  Future<void> unfollow(String userId) => guard(() async {
    await db
        .from('follows')
        .delete()
        .eq('follower_id', requireUid)
        .eq('following_id', userId);
  });

  Future<bool> isFollowing(String userId) => guard(() async {
    if (uid == null) return false;
    final row = await db
        .from('follows')
        .select('following_id')
        .eq('follower_id', requireUid)
        .eq('following_id', userId)
        .maybeSingle();
    return row != null;
  });

  Future<List<String>> myFollowingIds() => guard(() async {
    if (uid == null) return <String>[];
    final rows = await db
        .from('follows')
        .select('following_id')
        .eq('follower_id', requireUid);
    return rows.map((r) => r['following_id'] as String).toList();
  });

  Future<List<PublicProfile>> followersOf(
    String userId, {
    int page = 0,
    int size = 30,
  }) => guard(() async {
    final (from, to) = range(page, size);
    final rows = await db
        .from('follows')
        .select('follower_id')
        .eq('following_id', userId)
        .order('created_at', ascending: false)
        .range(from, to);
    return _profiles(rows.map((r) => r['follower_id'] as String).toList());
  });

  Future<List<PublicProfile>> followingOf(
    String userId, {
    int page = 0,
    int size = 30,
  }) => guard(() async {
    final (from, to) = range(page, size);
    final rows = await db
        .from('follows')
        .select('following_id')
        .eq('follower_id', userId)
        .order('created_at', ascending: false)
        .range(from, to);
    return _profiles(rows.map((r) => r['following_id'] as String).toList());
  });

  Future<List<PublicProfile>> _profiles(List<String> ids) async {
    if (ids.isEmpty) return const [];
    final rows = await db.from('public_profiles').select().inFilter('id', ids);
    final byId = {
      for (final r in rows) r['id'] as String: PublicProfile.fromJson(r),
    };
    return [
      for (final id in ids)
        if (byId[id] != null) byId[id]!,
    ];
  }
}
