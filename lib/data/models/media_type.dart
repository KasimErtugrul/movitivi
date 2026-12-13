enum MediaType {
  movie,
  tv,
  person;

  String get value => name;

  String get label => switch (this) {
        MediaType.movie => 'Film',
        MediaType.tv => 'Dizi',
        MediaType.person => 'Kişi',
      };

  static MediaType? tryParse(Object? raw) {
    for (final t in MediaType.values) {
      if (t.name == raw) return t;
    }
    return null;
  }

  static MediaType parse(Object? raw) =>
      tryParse(raw) ?? (throw ArgumentError('Bilinmeyen media_type: $raw'));
}