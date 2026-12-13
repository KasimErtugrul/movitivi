import '../../core/errors/app_exception.dart';
import '../models/lookups.dart';
import '../models/media_type.dart';
import 'base_repository.dart';

class LookupRepository extends BaseRepository {
  LookupRepository(super.db);

  List<ShareType> _shareTypes = const [];
  List<MoodType> _moodTypes = const [];
  Map<ListType, int> _listTypeIds = const {};
  bool _loaded = false;

  bool get isLoaded => _loaded;

  Future<void> load({bool force = false}) => guard(() async {
    if (_loaded && !force) return;

    final shareRows = await db.from('share_types').select().order('id');
    final moodRows = await db.from('mood_types').select().order('id');
    final listRows = await db.from('list_types').select();

    _shareTypes = shareRows.map(ShareType.fromJson).toList();
    _moodTypes = moodRows.map(MoodType.fromJson).toList();
    _listTypeIds = {
      for (final r in listRows)
        if (ListType.fromSlug(r['slug'] as String) != null)
          ListType.fromSlug(r['slug'] as String)!: (r['id'] as num).toInt(),
    };
    _loaded = true;
  });

  /// Lookup'ları ihtiyaç anında (tembel) yükler. Açılıştaki `load()` başarısız
  /// olsa bile (bootstrap sessizce yutuyor) ilk kullanımda burada tekrar denenir.
  Future<void> ensureLoaded() async {
    if (_loaded) return;
    try {
      await load();
    } catch (_) {
      // Hata listTypeId()/listTypeFromId() üzerinden anlamlı mesajla düşer.
    }
  }

  List<ShareType> get shareTypes => _shareTypes;

  List<MoodType> moodTypesFor(MediaType type) =>
      _moodTypes.where((m) => m.mediaType == type).toList();

  ShareType? shareTypeBySlug(String slug) {
    for (final t in _shareTypes) {
      if (t.slug == slug) return t;
    }
    return null;
  }

  int listTypeId(ListType type) {
    final id = _listTypeIds[type];
    if (id == null) {
      throw const ValidationException(
        message: 'Liste türleri şu an yüklenemedi, tekrar dene.',
      );
    }
    return id;
  }

  ListType? listTypeFromId(int id) {
    for (final e in _listTypeIds.entries) {
      if (e.value == id) return e.key;
    }
    return null;
  }
}
