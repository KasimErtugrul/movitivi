import 'package:get/get.dart';

import '../../core/controllers/paginated_controller.dart';
import '../../core/controllers/session_controller.dart';
import '../../core/controllers/view_state.dart';
import '../../data/models/comment.dart';
import '../../data/repositories/comment_repository.dart';
import '../feed/feed_controller.dart';

/// Bir paylaşımın yorumları ve yanıtları (Instagram tarzı: ana yorum + altında yanıtlar).
///
/// Ana yorumlar `items` listesindedir (sayfalı). Yanıtlar, kullanıcı "yanıtları gör"
/// deyince [toggleReplies] ile yüklenir ve `replies[anaYorumId]` altında tutulur.
/// Etiketle kaydet: tag = shareId.toString().
class CommentsController extends PaginatedController<Comment> {
  CommentsController({
    required this.shareId,
    required CommentRepository comments,
    required SessionController session,
  }) : _comments = comments,
       _session = session;

  final int shareId;
  final CommentRepository _comments;
  final SessionController _session;

  static String tagFor(int shareId) => shareId.toString();

  /// anaYorumId -> yüklenmiş yanıtlar. Listeyi içeride değiştirme, yenisini ata.
  final replies = <int, List<Comment>>{}.obs;
  final expanded = <int>{}.obs;
  final loadingReplies = <int>{}.obs;

  /// Şu an yanıtlanan yorum (composer'da "@ahmet'e yanıt veriyorsun" için). null = yeni yorum.
  final replyTarget = Rxn<Comment>();

  static const _replyPageSize = 10;
  final Map<int, int> _replyPage = {};
  final Map<int, bool> _replyHasMore = {};

  @override
  Object? idOf(Comment item) => item.id;

  @override
  void onInit() {
    super.onInit();
    refreshList();
  }

  @override
  Future<List<Comment>> fetchPage(int page, int size) =>
      _comments.fetchComments(shareId, page: page, size: size);

  bool isMine(Comment c) => c.userId != null && _session.isMe(c.userId);

  bool hasMoreReplies(int parentId) => _replyHasMore[parentId] ?? false;

  // ------------------------------------------------------------------
  // Yanıtları gösterme
  // ------------------------------------------------------------------

  Future<void> toggleReplies(Comment root) async {
    if (expanded.contains(root.id)) {
      expanded.remove(root.id);
      return;
    }
    expanded.add(root.id);
    if (!replies.containsKey(root.id)) await loadReplies(root.id);
  }

  /// [more] true ise bir sonraki sayfayı ekler.
  Future<void> loadReplies(int parentId, {bool more = false}) async {
    if (loadingReplies.contains(parentId)) return;
    loadingReplies.add(parentId);
    try {
      final page = more ? (_replyPage[parentId] ?? 0) : 0;
      final fetched = await _comments.fetchReplies(
        parentId,
        page: page,
        size: _replyPageSize,
      );
      _replyPage[parentId] = page + 1;
      _replyHasMore[parentId] = fetched.length >= _replyPageSize;
      final current = more
          ? (replies[parentId] ?? const <Comment>[])
          : const <Comment>[];
      replies[parentId] = _merge(current, fetched);
    } catch (e) {
      handleError(e);
    } finally {
      loadingReplies.remove(parentId);
    }
  }

  // ------------------------------------------------------------------
  // Yazma
  // ------------------------------------------------------------------

  void startReply(Comment target) {
    if (target.isDeleted) return;
    replyTarget.value = target;
  }

  void cancelReply() => replyTarget.value = null;

  /// Composer'daki gönder butonu. [replyTarget] doluysa yanıt, boşsa yeni yorum yazar.
  /// Başarılıysa true döner (arayüz metin alanını temizler).
  Future<bool> send(String body) async {
    if (isBusy.value) return false;
    if (!await _session.ensureLoggedIn()) return false;

    final target = replyTarget.value;
    isBusy.value = true;
    try {
      clearError();
      final created = await _comments.add(
        shareId: shareId,
        body: body,
        parentId:
            target?.id, // yanıta yanıt verilirse veritabanı ana yoruma bağlar
      );
      _insertCreated(created);
      replyTarget.value = null;
      _bumpFeed(1);
      return true;
    } catch (e) {
      handleError(e);
      return false;
    } finally {
      isBusy.value = false;
    }
  }

  void _insertCreated(Comment created) {
    final rootId = created.parentId;
    if (rootId == null) {
      if (items.every((c) => c.id != created.id)) items.insert(0, created);
      if (state.value != ViewState.success) {
        state.value = ViewState.success;
      }
      return;
    }
    _update(rootId, (c) => c.copyWith(replyCount: c.replyCount + 1));
    expanded.add(rootId);
    final existing = replies[rootId];
    if (existing == null) {
      loadReplies(
        rootId,
      ); // henüz yüklenmemişse tümünü (yeni yanıt dahil) getir
    } else {
      replies[rootId] = _merge(existing, [created]);
    }
  }

  Future<bool> edit(Comment comment, String body) async {
    if (!isMine(comment)) return false;
    final updated = await run(
      () => _comments.edit(comment.id, body),
      busy: true,
    );
    if (updated == null) return false;
    _update(comment.id, (_) => updated);
    return true;
  }

  Future<bool> delete(Comment comment) async {
    if (!isMine(comment)) return false;
    final ok = await attempt(() => _comments.delete(comment.id));
    if (!ok) return false;

    if (comment.isReply) {
      final rootId = comment.parentId!;
      final list = replies[rootId];
      if (list != null) {
        replies[rootId] = list.where((c) => c.id != comment.id).toList();
      }
      _update(
        rootId,
        (c) => c.copyWith(replyCount: c.replyCount > 0 ? c.replyCount - 1 : 0),
      );
    } else if (comment.replyCount > 0) {
      // Yanıtı olan yorum "silindi" olarak kalır.
      _update(comment.id, (c) => c.asDeleted());
    } else {
      items.removeWhere((c) => c.id == comment.id);
    }
    _bumpFeed(-1);
    return true;
  }

  // ------------------------------------------------------------------
  // Beğeni ve bildirme
  // ------------------------------------------------------------------

  Future<void> toggleLike(Comment comment) async {
    if (comment.isDeleted) return;
    if (!await _session.ensureLoggedIn()) return;

    final liking = !comment.likedByMe;
    _update(
      comment.id,
      (c) => c.copyWith(
        likedByMe: liking,
        likeCount: c.likeCount + (liking ? 1 : -1),
      ),
    );
    try {
      if (liking) {
        await _comments.like(comment.id);
      } else {
        await _comments.unlike(comment.id);
      }
    } catch (e) {
      _update(
        comment.id,
        (c) => c.copyWith(
          likedByMe: !liking,
          likeCount: c.likeCount + (liking ? -1 : 1),
        ),
      );
      handleError(e);
    }
  }

  Future<bool> report(Comment comment, {String? reason}) async {
    if (!await _session.ensureLoggedIn()) return false;
    return attempt(() => _comments.report(comment.id, reason: reason));
  }

  // ------------------------------------------------------------------
  // yardımcılar
  // ------------------------------------------------------------------

  /// Yorumu (ana ya da yanıt) bulup [change] ile değiştirir.
  void _update(int id, Comment Function(Comment) change) {
    final i = items.indexWhere((c) => c.id == id);
    if (i >= 0) {
      items[i] = change(items[i]);
      return;
    }
    for (final entry in replies.entries.toList()) {
      final j = entry.value.indexWhere((c) => c.id == id);
      if (j < 0) continue;
      final next = [...entry.value];
      next[j] = change(next[j]);
      replies[entry.key] = next;
      return;
    }
  }

  /// Aynı yorumun iki kez eklenmesini önler (id'ye göre).
  List<Comment> _merge(List<Comment> current, List<Comment> incoming) {
    final seen = current.map((c) => c.id).toSet();
    return [...current, ...incoming.where((c) => !seen.contains(c.id))];
  }

  void _bumpFeed(int delta) {
    if (Get.isRegistered<FeedController>()) {
      Get.find<FeedController>().adjustCommentCount(shareId, delta);
    }
  }
}
