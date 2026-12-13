int asInt(Object? v) => (v as num).toInt();

int? asIntOrNull(Object? v) => v == null ? null : (v as num).toInt();

double? asDoubleOrNull(Object? v) => v == null ? null : (v as num).toDouble();

String? asStringOrNull(Object? v) =>
    (v is String && v.trim().isNotEmpty) ? v : null;

Map<String, dynamic> asMap(Object? v) => (v as Map).cast<String, dynamic>();

DateTime? parseDate(Object? v) {
  if (v is! String || v.isEmpty) return null;
  return DateTime.tryParse(v);
}

String? dateToDb(DateTime? d) =>
    d == null ? null : d.toIso8601String().split('T').first;

DateTime parseTimestamp(Object? v) => DateTime.parse(v as String).toLocal();

DateTime? parseTimestampOrNull(Object? v) =>
    v == null ? null : DateTime.parse(v as String).toLocal();

String escapeLike(String input) => input
    .replaceAll(r'\', r'\\')
    .replaceAll('%', r'\%')
    .replaceAll('_', r'\_');