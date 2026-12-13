import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors/app_exception.dart';
import '../models/feed_item.dart';
import '../models/media_type.dart';
import 'base_repository.dart';
import 'media_cache_repository.dart';

class ShareRepository extends BaseRepository {
  ShareRepository(super.db, this._cache);

  final MediaCacheRepository _cache;

  static const minCommentLength = 150;
  static const maxCommentLength = 5000;

  Future<bool> isShared(MediaType type, int itemId) => guard(() async {
    final res = await db.rpc(
      'is_shared',
      params: {'p_media_type': type.value, 'p_item_id': itemId},
    );
    return res == true;
  });

  Future<Set<int>> sharedIds(MediaType type, List<int> ids) => guard(() async {
    if (ids.isEmpty) return <int>{};
    final (table, column) = _subtype(type);
    final rows = await db.from(table).select(column).inFilter(column, ids);
    return rows.map((r) => (r[column] as num).toInt()).toSet();
  });

  Future<int> share({
    required MediaType mediaType,
    required int itemId,
    required int shareTypeId,
    required int moodTypeId,
    required String comment,
  }) async {
    try {
      if (uid == null) throw const UnauthorizedException();
      final text = comment.trim();
      _validateComment(text);
      if (await isShared(mediaType, itemId)) {
        throw const AlreadySharedException();
      }
      await _cache.ensureCached(mediaType, itemId);

      final res = await db.rpc(
        'share_item',
        params: {
          'p_media_type': mediaType.value,
          'p_item_id': itemId,
          'p_share_type_id': shareTypeId,
          'p_mood_type_id': moodTypeId,
          'p_comment': text,
        },
      );
      return (res as num).toInt();
    } on PostgrestException catch (e) {
      if (e.code == '23505') throw const AlreadySharedException();
      throw AppException.from(e);
    } catch (e) {
      throw AppException.from(e);
    }
  }

  Future<void> updateShare(
    int shareId, {
    String? comment,
    int? shareTypeId,
    int? moodTypeId,
  }) => guard(() async {
    final changes = <String, dynamic>{
      if (comment != null) 'comment': comment.trim(),
      'share_type_id': ?shareTypeId,
      if (moodTypeId != null) 'mood_type_id': moodTypeId,
    };
    if (changes.isEmpty) return;
    // DB CHECK kısıtıyla aynı limitler; hatayı kendi validation'ımızla verir.
    final text = changes['comment'] as String?;
    if (text != null) _validateComment(text);
    await db.from('shares').update(changes).eq('id', shareId);
  });

  /// DB CHECK (150-5000) ile aynı sınırlar; hatayı kullanıcıya Türkçe verir.
  void _validateComment(String text) {
    if (text.length < minCommentLength) {
      throw ValidationException(
        message: 'Yazın en az $minCommentLength karakter olmalı.',
      );
    }
    if (text.length > maxCommentLength) {
      throw ValidationException(
        message: 'Yazın en fazla $maxCommentLength karakter olabilir.',
      );
    }
  }

  Future<void> deleteShare(int shareId) => guard(() async {
    await db.from('shares').delete().eq('id', shareId);
  });

  Future<List<FeedItem>> fetchFeed({
    int page = 0,
    int size = 20,
    MediaType? mediaType,
    String? userId,
    List<String>? userIds,
  }) => guard(() async {
    if (userIds != null && userIds.isEmpty) return <FeedItem>[];

    var query = db.from('feed').select();
    if (mediaType != null) query = query.eq('media_type', mediaType.value);
    if (userId != null) query = query.eq('user_id', userId);
    if (userIds != null) query = query.inFilter('user_id', userIds);

    final (from, to) = range(page, size);
    final rows = await query
        .order('created_at', ascending: false)
        .range(from, to);

    return _markAgreed(rows.map(FeedItem.fromJson).toList());
  });

  /// Ana sayfanın küratörlü sıraları: tek sorguda sıralı + sınırlı çekim.
  ///
  /// `feed` view'ının kolonları üzerinden çalışır (şema değişikliği gerekmez):
  /// - [orderBy]: `created_at` (Tazeler), `agreement_count` (Çok Katılınanlar),
  ///   `comment_count` (Çok Yorumlananlar) vb.
  /// - [mood]: view'ın mood etiket metnine eşitlik filtresi ("Modunu seç" sırası).
  /// - [userIds]: takip sıraları için.
  Future<List<FeedItem>> fetchCurated({
    required String orderBy,
    bool ascending = false,
    String? mood,
    MediaType? mediaType,
    List<String>? userIds,
    int limit = 12,
  }) => guard(() async {
    if (userIds != null && userIds.isEmpty) return <FeedItem>[];

    var query = db.from('feed').select();
    if (mood != null && mood.isNotEmpty) query = query.eq('mood', mood);
    if (mediaType != null) query = query.eq('media_type', mediaType.value);
    if (userIds != null) query = query.inFilter('user_id', userIds);

    final rows = await query.order(orderBy, ascending: ascending).limit(limit);
    return _markAgreed(rows.map(FeedItem.fromJson).toList());
  });

  Future<FeedItem?> fetchShare(int shareId) => guard(() async {
    final row = await db
        .from('feed')
        .select()
        .eq('share_id', shareId)
        .maybeSingle();
    if (row == null) return null;
    return (await _markAgreed([FeedItem.fromJson(row)])).first;
  });

  Future<FeedItem?> fetchShareForItem(MediaType type, int itemId) =>
      guard(() async {
        final row = await db
            .from('feed')
            .select()
            .eq('media_type', type.value)
            .eq('item_id', itemId)
            .maybeSingle();
        if (row == null) return null;
        return (await _markAgreed([FeedItem.fromJson(row)])).first;
      });

  /// Katılma kaydı. Tablo INSERT-only'dir (UPDATE politikası yok); zaten
  /// katılmışsa 23505 sessizce yutulur (istenen durum zaten gerçekleşmiş).
  Future<void> agree(int shareId) => guard(() async {
    try {
      await db.from('share_agreements').insert({
        'share_id': shareId,
        'user_id': requireUid,
      });
    } on PostgrestException catch (e) {
      if (e.code != '23505') rethrow;
    }
  });

  Future<void> unagree(int shareId) => guard(() async {
    await db
        .from('share_agreements')
        .delete()
        .eq('share_id', shareId)
        .eq('user_id', requireUid);
  });

  Future<Set<int>> myAgreedShareIds(List<int> shareIds) => guard(() async {
    if (uid == null || shareIds.isEmpty) return <int>{};
    final rows = await db
        .from('share_agreements')
        .select('share_id')
        .eq('user_id', requireUid)
        .inFilter('share_id', shareIds);
    return rows.map((r) => (r['share_id'] as num).toInt()).toSet();
  });

  /// Rapor tablosu append-only'dir; aynı kullanıcı ikinci kez raporlayamaz.
  /// 23505 => anlamlı bir Türkçe doğrulama hatasına çevrilir.
  Future<void> report(int shareId, {String? reason}) => guard(() async {
    try {
      await db.from('share_reports').insert({
        'share_id': shareId,
        'reporter_id': requireUid,
        'reason': reason,
      });
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw const ValidationException(
          message: 'Bu içeriği zaten bildirmişsin.',
        );
      }
      rethrow;
    }
  });

  (String, String) _subtype(MediaType type) => switch (type) {
    MediaType.movie => ('shared_movies', 'movie_id'),
    MediaType.tv => ('shared_shows', 'show_id'),
    MediaType.person => ('shared_people', 'people_id'),
  };

  Future<List<FeedItem>> _markAgreed(List<FeedItem> items) async {
    if (uid == null || items.isEmpty) return items;
    final agreed = await myAgreedShareIds(items.map((e) => e.shareId).toList());
    return items
        .map(
          (e) => agreed.contains(e.shareId) ? e.copyWith(agreedByMe: true) : e,
        )
        .toList();
  }
}
