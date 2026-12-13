import '../../core/utils/json_utils.dart';
import 'media_type.dart';

class FeedItem {
  const FeedItem({
    required this.shareId,
    required this.mediaType,
    required this.userId,
    required this.username,
    required this.itemId,
    required this.title,
    required this.shareType,
    required this.mood,
    required this.comment,
    required this.createdAt,
    this.fullName,
    this.avatarUrl,
    this.imagePath,
    this.commentCount = 0,
    this.agreementCount = 0,
    this.agreedByMe = false,
  });

  final int shareId;
  final MediaType mediaType;
  final String userId;
  final String username;
  final String? fullName;
  final String? avatarUrl;

  final int itemId;
  final String title;
  final String? imagePath;

  final String shareType;
  final String mood;
  final String comment;
  final DateTime createdAt;
  final int commentCount;
  final int agreementCount;
  final bool agreedByMe;

  String get authorName => fullName ?? username;

  factory FeedItem.fromJson(Map<String, dynamic> j) => FeedItem(
        shareId: asInt(j['share_id']),
        mediaType: MediaType.parse(j['media_type']),
        userId: j['user_id'] as String,
        username: j['username'] as String,
        fullName: asStringOrNull(j['full_name']),
        avatarUrl: asStringOrNull(j['avatar_url']),
        itemId: asInt(j['item_id']),
        title: (j['title'] as String?) ?? '',
        imagePath: asStringOrNull(j['image_path']),
        shareType: (j['share_type'] as String?) ?? '',
        mood: (j['mood'] as String?) ?? '',
        comment: j['comment'] as String,
        createdAt: parseTimestamp(j['created_at']),
        commentCount: asIntOrNull(j['comment_count']) ?? 0,
        agreementCount: asIntOrNull(j['agreement_count']) ?? 0,
      );

  FeedItem copyWith({
    int? commentCount,
    int? agreementCount,
    bool? agreedByMe,
  }) =>
      FeedItem(
        shareId: shareId,
        mediaType: mediaType,
        userId: userId,
        username: username,
        fullName: fullName,
        avatarUrl: avatarUrl,
        itemId: itemId,
        title: title,
        imagePath: imagePath,
        shareType: shareType,
        mood: mood,
        comment: comment,
        createdAt: createdAt,
        commentCount: commentCount ?? this.commentCount,
        agreementCount: agreementCount ?? this.agreementCount,
        agreedByMe: agreedByMe ?? this.agreedByMe,
      );
}