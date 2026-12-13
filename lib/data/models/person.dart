import '../../core/utils/json_utils.dart';
import 'media_summary.dart';
import 'media_type.dart';

class Person {
  const Person({
    required this.id,
    required this.name,
    this.biography,
    this.birthday,
    this.deathday,
    this.gender,
    this.knownForDepartment,
    this.placeOfBirth,
    this.profilePath,
  });

  final int id;
  final String name;
  final String? biography;
  final DateTime? birthday;
  final DateTime? deathday;
  final int? gender;
  final String? knownForDepartment;
  final String? placeOfBirth;
  final String? profilePath;

  factory Person.fromJson(Map<String, dynamic> j) => Person(
        id: asInt(j['id']),
        name: (j['name'] as String?) ?? '',
        biography: asStringOrNull(j['biography']),
        birthday: parseDate(j['birthday']),
        deathday: parseDate(j['deathday']),
        gender: asIntOrNull(j['gender']),
        knownForDepartment: asStringOrNull(j['known_for_department']),
        placeOfBirth: asStringOrNull(j['place_of_birth']),
        profilePath: asStringOrNull(j['profile_path']),
      );

  Map<String, dynamic> toDb() => {
        'id': id,
        'name': name,
        'biography': biography,
        'birthday': dateToDb(birthday),
        'deathday': dateToDb(deathday),
        'gender': gender,
        'known_for_department': knownForDepartment,
        'place_of_birth': placeOfBirth,
        'profile_path': profilePath,
      };

  Person copyWith({String? biography}) => Person(
        id: id,
        name: name,
        biography: biography ?? this.biography,
        birthday: birthday,
        deathday: deathday,
        gender: gender,
        knownForDepartment: knownForDepartment,
        placeOfBirth: placeOfBirth,
        profilePath: profilePath,
      );

  MediaSummary toSummary() => MediaSummary(
        mediaType: MediaType.person,
        id: id,
        title: name,
        imagePath: profilePath,
        subtitle: knownForDepartment,
      );
}