import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors/app_exception.dart';

abstract class BaseRepository {
  BaseRepository(this.db);

  final SupabaseClient db;

  String? get uid => db.auth.currentUser?.id;

  String get requireUid => uid ?? (throw const UnauthorizedException());

  (int from, int to) range(int page, int size) =>
      (page * size, page * size + size - 1);
}
