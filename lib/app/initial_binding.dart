import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/controllers/session_controller.dart';
import '../core/services/auth_service.dart';
import '../core/services/tmdb_client.dart';
import '../data/repositories/account_repository.dart';
import '../data/repositories/comment_repository.dart';
import '../data/repositories/discovery_repository.dart';
import '../data/repositories/follow_repository.dart';
import '../data/repositories/list_repository.dart';
import '../data/repositories/lookup_repository.dart';
import '../data/repositories/media_cache_repository.dart';
import '../data/repositories/profile_repository.dart';
import '../data/repositories/share_repository.dart';
import '../data/repositories/tmdb_repository.dart';

/// Tüm servis ve repository'leri uygulama boyunca yaşayacak şekilde kaydeder.
/// Controller'larda: `Get.find<ShareRepository>()`.
class InitialBinding extends Bindings {
  @override
  void dependencies() {
    final db = Supabase.instance.client;

    final auth = Get.put<AuthService>(AuthService(db), permanent: true);
    Get.put<TmdbClient>(TmdbClient(), permanent: true);

    final tmdb = Get.put<TmdbRepository>(
      TmdbRepository(Get.find<TmdbClient>()),
      permanent: true,
    );
    final lookups = Get.put<LookupRepository>(
      LookupRepository(db),
      permanent: true,
    );
    final cache = Get.put<MediaCacheRepository>(
      MediaCacheRepository(db, tmdb),
      permanent: true,
    );
    final shares = Get.put<ShareRepository>(
      ShareRepository(db, cache),
      permanent: true,
    );

    Get.put<CommentRepository>(CommentRepository(db), permanent: true);
    Get.put<ListRepository>(
      ListRepository(db, lookups, cache),
      permanent: true,
    );
    final profiles = Get.put<ProfileRepository>(
      ProfileRepository(db),
      permanent: true,
    );
    final follows = Get.put<FollowRepository>(
      FollowRepository(db),
      permanent: true,
    );
    Get.put<AccountRepository>(AccountRepository(db), permanent: true);
    Get.put<DiscoveryRepository>(
      DiscoveryRepository(tmdb, shares),
      permanent: true,
    );

    // Oturum controller'ı: giriş/çıkışta profil, takip ve rıza durumunu yönetir.
    Get.put<SessionController>(
      SessionController(auth, profiles, follows),
      permanent: true,
    );
  }
}
