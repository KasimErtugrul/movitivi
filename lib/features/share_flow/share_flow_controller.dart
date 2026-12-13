import 'package:get/get.dart';

import '../../core/controllers/base_controller.dart';
import '../../core/controllers/session_controller.dart';
import '../../core/errors/app_exception.dart';
import '../../data/models/lookups.dart';
import '../../data/models/media_type.dart';
import '../../data/repositories/lookup_repository.dart';
import '../../data/repositories/share_repository.dart';
import '../discovery/discovery_controller.dart';
import '../feed/feed_controller.dart';
import '../media_detail/media_detail_controller.dart';

enum ShareStep { mood, type, write }

/// Öner akışı: etiket (çerezlik...) seç -> yazı türü (makale/yorum/öneri) -> metin -> paylaş.
class ShareFlowController extends BaseController {
  ShareFlowController({
    required this.mediaType,
    required this.itemId,
    required this.title,
    required LookupRepository lookups,
    required ShareRepository shares,
    required SessionController session,
  })  : _lookups = lookups,
        _shares = shares,
        _session = session;

  final MediaType mediaType;
  final int itemId;

  /// Başlık sadece arayüzde göstermek içindir.
  final String title;

  final LookupRepository _lookups;
  final ShareRepository _shares;
  final SessionController _session;

  final step = ShareStep.mood.obs;
  final moods = <MoodType>[].obs;
  final shareTypes = <ShareType>[].obs;
  final selectedMood = Rxn<MoodType>();
  final selectedType = Rxn<ShareType>();
  final text = ''.obs;

  final isLoadingLookups = true.obs;

  /// Akış sırasında içerik başkası tarafından önerilmişse true olur.
  final alreadyShared = false.obs;

  /// Başarılı paylaşımın id'si (arayüz bunu görünce sayfayı kapatır / yönlendirir).
  final createdShareId = Rxn<int>();

  static const minLength = ShareRepository.minCommentLength;
  static const maxLength = ShareRepository.maxCommentLength;

  int get charCount => text.value.trim().length;
  int get remainingToMin => charCount >= minLength ? 0 : minLength - charCount;
  bool get textValid => charCount >= minLength && charCount <= maxLength;

  bool get canGoNext => switch (step.value) {
        ShareStep.mood => selectedMood.value != null,
        ShareStep.type => selectedType.value != null,
        ShareStep.write => textValid,
      };

  @override
  void onInit() {
    super.onInit();
    _init();
  }

  Future<void> _init() async {
    isLoadingLookups.value = true;
    try {
      if (!_lookups.isLoaded) await _lookups.load();
      moods.assignAll(_lookups.moodTypesFor(mediaType));
      shareTypes.assignAll(_lookups.shareTypes);
      alreadyShared.value = await _shares.isShared(mediaType, itemId);
    } catch (e) {
      handleError(e);
    } finally {
      isLoadingLookups.value = false;
    }
  }

  void selectMood(MoodType mood) => selectedMood.value = mood;
  void selectType(ShareType type) => selectedType.value = type;
  void setText(String value) => text.value = value;

  /// Sonraki adım. Son adımda değilse true döner; son adımdaysa [submit] kullan.
  bool next() {
    if (!canGoNext) return false;
    switch (step.value) {
      case ShareStep.mood:
        step.value = ShareStep.type;
        return true;
      case ShareStep.type:
        step.value = ShareStep.write;
        return true;
      case ShareStep.write:
        return false;
    }
  }

  /// Önceki adıma döner. İlk adımdaysa false döner (arayüz sayfadan çıkmalı).
  bool back() {
    switch (step.value) {
      case ShareStep.mood:
        return false;
      case ShareStep.type:
        step.value = ShareStep.mood;
        return true;
      case ShareStep.write:
        step.value = ShareStep.type;
        return true;
    }
  }

  Future<bool> submit() async {
    if (isBusy.value) return false;
    if (!await _session.ensureLoggedIn()) return false;

    final mood = selectedMood.value;
    final type = selectedType.value;
    if (mood == null || type == null || !textValid) {
      handleError(const ValidationException(
          message: 'Lütfen tüm adımları tamamla.'));
      return false;
    }

    isBusy.value = true;
    try {
      clearError();
      final id = await _shares.share(
        mediaType: mediaType,
        itemId: itemId,
        shareTypeId: type.id,
        moodTypeId: mood.id,
        comment: text.value,
      );
      createdShareId.value = id;
      _notifyOthers();
      return true;
    } on AlreadySharedException catch (e) {
      alreadyShared.value = true;
      handleError(e);
      return false;
    } catch (e) {
      handleError(e);
      return false;
    } finally {
      isBusy.value = false;
    }
  }

  /// Açık olan diğer ekranların controller'larını güncel tutar.
  void _notifyOthers() {
    if (Get.isRegistered<FeedController>()) {
      Get.find<FeedController>().refreshList(silent: true);
    }
    final detailTag = MediaDetailController.tagFor(mediaType, itemId);
    if (Get.isRegistered<MediaDetailController>(tag: detailTag)) {
      Get.find<MediaDetailController>(tag: detailTag).reloadShareInfo();
    }
    if (Get.isRegistered<DiscoveryController>()) {
      Get.find<DiscoveryController>().removeShared(mediaType, itemId);
    }
  }
}
