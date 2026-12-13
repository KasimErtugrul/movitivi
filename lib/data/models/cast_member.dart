import '../../core/utils/json_utils.dart';

class CastMember {
  const CastMember({
    required this.personId,
    required this.name,
    this.character,
    this.profilePath,
  });

  final int personId;
  final String name;
  final String? character;
  final String? profilePath;

  factory CastMember.fromTmdb(Map<String, dynamic> j) => CastMember(
        personId: asInt(j['id']),
        name: (j['name'] as String?) ?? '',
        character: asStringOrNull(j['character']),
        profilePath: asStringOrNull(j['profile_path']),
      );
}