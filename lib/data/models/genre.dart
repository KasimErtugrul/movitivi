import '../../core/utils/json_utils.dart';

class Genre {
  const Genre({required this.id, required this.name});

  final int id;
  final String name;

  factory Genre.fromJson(Map<String, dynamic> j) =>
      Genre(id: asInt(j['id']), name: (j['name'] as String?) ?? '');

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}
