import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors/app_exception.dart';
import '../models/comment.dart';
import 'base_repository.dart';

class CommentRepository extends BaseRepository {
  CommentRepository(super.db);

  static const maxLength = 1000;

  Future<List<Comment>> fetchComments(
    int shareId, {
    int page = 0,
    int size = 20,
  }) => guard(() async {
    final (from, to) = range(page, size);
    final rows = await db
        .from('comment_thread')
        .select()
        .eq('share_id', shareId)
        .isFilter('parent_id', null)
        .order('created_at', ascending: false)
        .range(from, to);
    return rows.map(Comment.fromJson).toList();
  });

  Future<List<Comment>> fetchReplies(
    int parentId, {
    int page = 0,
    int size = 20,
  }) => guard(() async {
    final (from, to) = range(page, size);
    final rows = await db
        .from('comment_thread')
        .select()
        .eq('parent_id', parentId)
        .order('created_at', ascending: true)
        .range(from, to);
    return rows.map(Comment.fromJson).toList();
  });

  Future<Comment> add({
    required int shareId,
    required String body,
    int? parentId,
  }) => guard(() async {
    final text = _validated(body);
    final inserted = await db
        .from('share_comments')
        .insert({
          'share_id': shareId,
          'user_id': requireUid,
          'body': text,
          if (parentId != null) 'parent_id': parentId,
        })
        .select('id')
        .single();
    return _fetchOne((inserted['id'] as num).toInt());
  });

  Future<Comment> edit(int commentId, String body) => guard(() async {
    final text = _validated(body);
    await db
        .from('share_comments')
        .update({'body': text})
        .eq('id', commentId)
        .eq('user_id', requireUid);
    return _fetchOne(commentId);
  });

  Future<void> delete(int commentId) => guard(() async {
    await db.rpc('delete_comment', params: {'p_comment_id': commentId});
  });

  /// Beğeni kaydı. Tablo INSERT-only'dir (UPDATE politikası yok); zaten
  /// beğenilmişse 23505 sessizce yutulur.
  Future<void> like(int commentId) => guard(() async {
    try {
      await db.from('comment_likes').insert({
        'comment_id': commentId,
        'user_id': requireUid,
      });
    } on PostgrestException catch (e) {
      if (e.code != '23505') rethrow;
    }
  });

  Future<void> unlike(int commentId) => guard(() async {
    await db
        .from('comment_likes')
        .delete()
        .eq('comment_id', commentId)
        .eq('user_id', requireUid);
  });

  /// Rapor tablosu append-only'dir; aynı kullanıcı aynı yorumu iki kez
  /// raporlayamaz. 23505 => anlamlı bir Türkçe doğrulama hatasına çevrilir.
  Future<void> report(int commentId, {String? reason}) => guard(() async {
    try {
      await db.from('comment_reports').insert({
        'comment_id': commentId,
        'reporter_id': requireUid,
        'reason': reason,
      });
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw const ValidationException(
          message: 'Bu yorumu zaten bildirmişsin.',
        );
      }
      rethrow;
    }
  });

  String _validated(String body) {
    final text = body.trim();
    if (text.isEmpty) {
      throw const ValidationException(message: 'Yorum boş olamaz.');
    }
    if (text.length > maxLength) {
      throw ValidationException(
        message: 'Yorum en fazla $maxLength karakter olabilir.',
      );
    }
    return text;
  }

  Future<Comment> _fetchOne(int id) async {
    final row = await db.from('comment_thread').select().eq('id', id).single();
    return Comment.fromJson(row);
  }
}
