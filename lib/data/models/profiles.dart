import '../../core/utils/json_utils.dart';

class PublicProfile {
  const PublicProfile({
    required this.id,
    required this.username,
    this.avatarUrl,
    this.fullName,
  });

  final String id;
  final String username;
  final String? avatarUrl;
  final String? fullName;

  String get displayName => fullName ?? username;

  factory PublicProfile.fromJson(Map<String, dynamic> j) => PublicProfile(
        id: j['id'] as String,
        username: j['username'] as String,
        avatarUrl: asStringOrNull(j['avatar_url']),
        fullName: asStringOrNull(j['full_name']),
      );
}

class MyProfile {
  const MyProfile({
    required this.id,
    required this.username,
    required this.name,
    required this.surname,
    this.avatarUrl,
  });

  final String id;
  final String username;
  final String name;
  final String surname;
  final String? avatarUrl;

  String get fullName => '$name $surname'.trim();

  factory MyProfile.fromJson(Map<String, dynamic> j) {
    final p = j['user_private'];
    final Map<String, dynamic> priv = p is List
        ? (p.isEmpty ? <String, dynamic>{} : asMap(p.first))
        : (p == null ? <String, dynamic>{} : asMap(p));
    return MyProfile(
      id: j['id'] as String,
      username: j['username'] as String,
      avatarUrl: asStringOrNull(j['avatar_url']),
      name: (priv['name'] as String?) ?? '',
      surname: (priv['surname'] as String?) ?? '',
    );
  }
}

class ProfileStats {
  const ProfileStats({
    required this.shares,
    required this.followers,
    required this.following,
  });

  final int shares;
  final int followers;
  final int following;

  static const empty = ProfileStats(shares: 0, followers: 0, following: 0);

  factory ProfileStats.fromJson(Map<String, dynamic> j) => ProfileStats(
        shares: asInt(j['shares_count']),
        followers: asInt(j['followers_count']),
        following: asInt(j['following_count']),
      );
}

class PrivacySettings {
  const PrivacySettings({
    this.showFullName = false,
    this.showAvatar = false,
    this.showLists = false,
  });

  final bool showFullName;
  final bool showAvatar;
  final bool showLists;

  factory PrivacySettings.fromJson(Map<String, dynamic> j) => PrivacySettings(
        showFullName: j['show_full_name'] as bool? ?? false,
        showAvatar: j['show_avatar'] as bool? ?? false,
        showLists: j['show_lists'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'show_full_name': showFullName,
        'show_avatar': showAvatar,
        'show_lists': showLists,
      };

  PrivacySettings copyWith(
          {bool? showFullName, bool? showAvatar, bool? showLists}) =>
      PrivacySettings(
        showFullName: showFullName ?? this.showFullName,
        showAvatar: showAvatar ?? this.showAvatar,
        showLists: showLists ?? this.showLists,
      );
}

class ConsentStatus {
  const ConsentStatus({
    required this.slug,
    required this.granted,
    required this.documentVersion,
    required this.updatedAt,
  });

  final String slug;
  final bool granted;
  final String documentVersion;
  final DateTime updatedAt;

  factory ConsentStatus.fromJson(Map<String, dynamic> j) => ConsentStatus(
        slug: j['slug'] as String,
        granted: j['granted'] as bool,
        documentVersion: j['document_version'] as String,
        updatedAt: parseTimestamp(j['created_at']),
      );
}

class ConsentSlug {
  const ConsentSlug._();

  static const privacyNotice = 'privacy_notice';
  static const terms = 'terms';
  static const marketingEmail = 'marketing_email';
  static const analytics = 'analytics';
}