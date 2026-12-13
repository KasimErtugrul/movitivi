import '../../core/utils/json_utils.dart';

/// Bir yorum ya da yanıt (comment_thread view'ı).
/// Silinmiş yorumlarda [body], [userId] ve [username] null gelir ([isDeleted] true).
class Comment {
  const Comment({
    required this.id,
    required this.shareId,
    required this.createdAt,
    this.parentId,
    this.userId,
    this.username,
    this.fullName,
    this.avatarUrl,
    this.replyToUserId,
    this.replyToUsername,
    this.body,
    this.isDeleted = false,
    this.editedAt,
    this.likeCount = 0,
    this.replyCount = 0,
    this.likedByMe = false,
  });

  final int id;
  final int shareId;

  /// Ana yorumda null, yanıtta ana yorumun id'si.
  final int? parentId;
  final String? userId;
  final String? username;
  final String? fullName;
  final String? avatarUrl;

  /// "@ahmet'e yanıt" gösterimi için.
  final String? replyToUserId;
  final String? replyToUsername;
  final String? body;
  final bool isDeleted;
  final DateTime createdAt;
  final DateTime? editedAt;
  final int likeCount;
  final int replyCount;
  final bool likedByMe;

  bool get isReply => parentId != null;
  bool get isEdited => editedAt != null;
  String get authorName => fullName ?? username ?? '';

  factory Comment.fromJson(Map<String, dynamic> j) => Comment(
        id: asInt(j['id']),
        shareId: asInt(j['share_id']),
        parentId: asIntOrNull(j['parent_id']),
        userId: j['user_id'] as String?,
        username: j['username'] as String?,
        fullName: asStringOrNull(j['full_name']),
        avatarUrl: asStringOrNull(j['avatar_url']),
        replyToUserId: j['reply_to_user_id'] as String?,
        replyToUsername: j['reply_to_username'] as String?,
        body: j['body'] as String?,
        isDeleted: j['is_deleted'] as bool? ?? false,
        createdAt: parseTimestamp(j['created_at']),
        editedAt: parseTimestampOrNull(j['edited_at']),
        likeCount: asIntOrNull(j['like_count']) ?? 0,
        replyCount: asIntOrNull(j['reply_count']) ?? 0,
        likedByMe: j['liked_by_me'] as bool? ?? false,
      );

  Comment copyWith({
    String? body,
    int? likeCount,
    int? replyCount,
    bool? likedByMe,
    DateTime? editedAt,
  }) =>
      Comment(
        id: id,
        shareId: shareId,
        parentId: parentId,
        userId: userId,
        username: username,
        fullName: fullName,
        avatarUrl: avatarUrl,
        replyToUserId: replyToUserId,
        replyToUsername: replyToUsername,
        body: body ?? this.body,
        isDeleted: isDeleted,
        createdAt: createdAt,
        editedAt: editedAt ?? this.editedAt,
        likeCount: likeCount ?? this.likeCount,
        replyCount: replyCount ?? this.replyCount,
        likedByMe: likedByMe ?? this.likedByMe,
      );

  /// Silinmiş görünümü: içerik ve yazar bilgisi kalkar, yanıt sayısı korunur.
  Comment asDeleted() => Comment(
        id: id,
        shareId: shareId,
        parentId: parentId,
        createdAt: createdAt,
        isDeleted: true,
        replyCount: replyCount,
      );
}
