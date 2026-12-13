class TmdbImage {
  const TmdbImage._();

  static const _base = 'https://image.tmdb.org/t/p';

  static String? poster(String? path, {String size = 'w342'}) =>
      _build(path, size);

  static String? backdrop(String? path, {String size = 'w780'}) =>
      _build(path, size);

  static String? profile(String? path, {String size = 'w185'}) =>
      _build(path, size);

  static String? _build(String? path, String size) =>
      (path == null || path.isEmpty) ? null : '$_base/$size$path';
}
