import '../../core/errors/app_exception.dart';
import '../../core/utils/json_utils.dart';
import '../models/profiles.dart';
import 'base_repository.dart';

class ProfileRepository extends BaseRepository {
  ProfileRepository(super.db);

  Future<bool> isUsernameAvailable(String username) => guard(() async {
        final row = await db
            .from('public_profiles')
            .select('id')
            .eq('username', username.trim())
            .maybeSingle();
        return row == null;
      });

  Future<PublicProfile?> getPublicByUsername(String username) =>
      guard(() async {
        final row = await db
            .from('public_profiles')
            .select()
            .eq('username', username)
            .maybeSingle();
        return row == null ? null : PublicProfile.fromJson(row);
      });

  Future<PublicProfile?> getPublicById(String id) => guard(() async {
        final row = await db
            .from('public_profiles')
            .select()
            .eq('id', id)
            .maybeSingle();
        return row == null ? null : PublicProfile.fromJson(row);
      });

  Future<ProfileStats> getStats(String userId) => guard(() async {
        final row = await db
            .from('profile_stats')
            .select()
            .eq('user_id', userId)
            .maybeSingle();
        return row == null ? ProfileStats.empty : ProfileStats.fromJson(row);
      });

  Future<List<PublicProfile>> searchUsers(String query, {int limit = 20}) =>
      guard(() async {
        final q = query.trim();
        if (q.isEmpty) return const [];
        final rows = await db
            .from('public_profiles')
            .select()
            .ilike('username', '%${escapeLike(q)}%')
            .limit(limit);
        return rows.map(PublicProfile.fromJson).toList();
      });

  Future<MyProfile> getMyProfile() => guard(() async {
        final row = await db
            .from('users')
            .select('id, username, avatar_url, user_private(name, surname)')
            .eq('id', requireUid)
            .single();
        return MyProfile.fromJson(row);
      });

  Future<void> updateMyProfile({
    String? username,
    String? name,
    String? surname,
    String? avatarUrl,
  }) =>
      guard(() async {
        final id = requireUid;

        final publicChanges = <String, dynamic>{
          if (username != null) 'username': username.trim(),
          if (avatarUrl != null) 'avatar_url': avatarUrl,
        };
        final privateChanges = <String, dynamic>{
          if (name != null) 'name': name.trim(),
          if (surname != null) 'surname': surname.trim(),
        };

        if (publicChanges.isNotEmpty) {
          await db.from('users').update(publicChanges).eq('id', id);
        }
        if (privateChanges.isNotEmpty) {
          await db
              .from('user_private')
              .update(privateChanges)
              .eq('user_id', id);
        }
      });

  Future<PrivacySettings> getPrivacySettings() => guard(() async {
        final row = await db
            .from('user_privacy_settings')
            .select()
            .eq('user_id', requireUid)
            .single();
        return PrivacySettings.fromJson(row);
      });

  Future<void> updatePrivacySettings(PrivacySettings settings) =>
      guard(() async {
        await db
            .from('user_privacy_settings')
            .update(settings.toJson())
            .eq('user_id', requireUid);
      });

  Future<void> setConsent(String slug, bool granted, String version) =>
      guard(() async {
        await db.rpc('set_consent', params: {
          'p_slug': slug,
          'p_granted': granted,
          'p_version': version,
        });
      });

  Future<Map<String, ConsentStatus>> getConsents() => guard(() async {
        final rows = await db
            .from('current_consents')
            .select()
            .eq('user_id', requireUid);
        return {
          for (final r in rows)
            r['slug'] as String: ConsentStatus.fromJson(r),
        };
      });
}