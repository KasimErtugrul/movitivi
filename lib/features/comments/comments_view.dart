import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../core/controllers/view_state.dart';
import '../../core/widgets/report_dialog.dart';
import '../../data/models/comment.dart';
import 'comments_controller.dart';

/// Paylaşımın yorumları: ana yorumlar sayfalı, yanıtlar "yanıtları gör" ile
/// açılır. Composer en altta; [CommentsController.replyTarget] doluysa
/// yanıta yanıt yazılıyor.
class CommentsView extends StatefulWidget {
  const CommentsView({super.key});

  @override
  State<CommentsView> createState() => _CommentsViewState();
}

class _CommentsViewState extends State<CommentsView> {
  late final CommentsController _controller;
  final _scroll = ScrollController();
  final _input = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    final shareId = (Get.arguments as Map<String, dynamic>)['shareId'] as int;
    _controller = Get.find<CommentsController>(
      tag: CommentsController.tagFor(shareId),
    );
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 400) {
      _controller.loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Yorumlar')),
      body: Obx(() {
        final state = _controller.state.value;
        switch (state) {
          case ViewState.loading:
            return const Center(child: CircularProgressIndicator());
          case ViewState.error:
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 48,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    _controller.errorMessage.value ?? 'Bir sorun oluştu.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  OutlinedButton.icon(
                    onPressed: _controller.refreshList,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Tekrar dene'),
                  ),
                ],
              ),
            );
          case ViewState.empty:
            return _buildBody(empty: true);
          case ViewState.success:
            return _buildBody(empty: false);
        }
      }),
      // Composer
      bottomNavigationBar: _Composer(
        controller: _controller,
        input: _input,
        focus: _focus,
      ),
    );
  }

  Widget _buildBody({required bool empty}) {
    if (empty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.chat_bubble_outline_rounded,
              size: 56,
              color: AppColors.textMid,
            ),
            SizedBox(height: AppSpacing.md),
            Text('İlk yorumu sen yaz!'),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      itemCount: _visibleCount,
      itemBuilder: (context, i) {
        // son öğe: yükleniyor göstergesi
        if (i >= _controller.items.length) {
          return Obx(
            () => _controller.isLoadingMore.value
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : const SizedBox.shrink(),
          );
        }
        final c = _controller.items[i];
        return CommentTile(controller: _controller, comment: c);
      },
    );
  }

  int get _visibleCount => _controller.items.length + 1;
}

// ---------------------------------------------------------------------------
// Tek yorum (ana ya da yanıt)
// ---------------------------------------------------------------------------

class CommentTile extends StatelessWidget {
  const CommentTile({
    super.key,
    required this.controller,
    required this.comment,
    this.isReply = false,
  });

  final CommentsController controller;
  final Comment comment;
  final bool isReply;

  @override
  Widget build(BuildContext context) {
    final deleted = comment.isDeleted;

    return Padding(
      padding: EdgeInsets.only(
        left: isReply ? 28 : AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                // Yazar bilgisi: dokununca profil sayfasına gider.
                child: InkWell(
                  onTap: comment.isDeleted || comment.username == null
                      ? null
                      : () => Get.toNamed(
                          Routes.profile,
                          arguments: {'username': comment.username},
                        ),
                  borderRadius: AppRadius.field,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: AppColors.surfaceHigh,
                        backgroundImage: comment.avatarUrl != null
                            ? NetworkImage(comment.avatarUrl!)
                            : null,
                        child: comment.avatarUrl == null
                            ? const Icon(
                                Icons.person_rounded,
                                size: 15,
                                color: AppColors.textMid,
                              )
                            : null,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    comment.authorName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                if (comment.replyToUsername != null) ...[
                                  const SizedBox(width: 4),
                                  Text(
                                    '→ @${comment.replyToUsername}',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(color: AppColors.primary),
                                  ),
                                ],
                                const SizedBox(width: 6),
                                Text(
                                  _date,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: AppColors.textMid),
                                ),
                                if (comment.isEdited && !deleted) ...[
                                  const SizedBox(width: 4),
                                  Text(
                                    '· düzenlendi',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(color: AppColors.textMid),
                                  ),
                                ],
                              ],
                            ),
                            if (deleted)
                              Text(
                                'Bu yorum silindi.',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: AppColors.textMid,
                                      fontStyle: FontStyle.italic,
                                    ),
                              )
                            else
                              Text(
                                comment.body ?? '',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(height: 1.4),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (!deleted) _menu(context),
            ],
          ),
          if (!deleted) ...[
            // Eylem satırı: beğeni + yanıtla
            Row(
              children: [
                _LikeButton(
                  liked: comment.likedByMe,
                  count: comment.likeCount,
                  onTap: () => controller.toggleLike(comment),
                ),
                if (!isReply) ...[
                  const SizedBox(width: AppSpacing.md),
                  TextButton.icon(
                    onPressed: () {
                      controller.startReply(comment);
                      FocusScope.of(context).requestFocus(FocusNode());
                    },
                    icon: const Icon(Icons.reply_rounded, size: 16),
                    label: const Text('Yanıtla'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.textMid,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ],
            ),
            // Yanıtlar (sadece ana yorumda)
            if (!isReply)
              _RepliesSection(controller: controller, root: comment),
          ],
        ],
      ),
    );
  }

  String get _date {
    final d = comment.createdAt.toLocal();
    return '${d.day}.${d.month}.${d.year}';
  }

  Widget _menu(BuildContext context) => PopupMenuButton<String>(
    icon: const Icon(
      Icons.more_vert_rounded,
      size: 18,
      color: AppColors.textMid,
    ),
    onSelected: (v) => _onMenu(context, v),
    itemBuilder: (_) => [
      if (controller.isMine(comment)) ...[
        const PopupMenuItem(
          value: 'edit',
          child: Row(
            children: [
              Icon(Icons.edit_outlined, size: 18),
              SizedBox(width: 8),
              Text('Düzenle'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete_outline, size: 18),
              SizedBox(width: 8),
              Text('Sil'),
            ],
          ),
        ),
      ] else
        const PopupMenuItem(
          value: 'report',
          child: Row(
            children: [
              Icon(Icons.flag_outlined, size: 18),
              SizedBox(width: 8),
              Text('Bildir'),
            ],
          ),
        ),
    ],
  );

  Future<void> _onMenu(BuildContext context, String action) async {
    switch (action) {
      case 'edit':
        _showEditDialog(context);
      case 'delete':
        Get.defaultDialog(
          title: 'Yorumu sil',
          titleStyle: const TextStyle(fontWeight: FontWeight.w700),
          middleText: comment.isReply
              ? 'Bu yanıtı silmek istediğinden emin misin?'
              : 'Bu yorumu silmek istediğinden emin misin? '
                    'Yanıtları varsa "silindi" olarak görünmeye devam eder.',
          textCancel: 'Vazgeç',
          textConfirm: 'Sil',
          confirmTextColor: Colors.white,
          buttonColor: AppColors.primary,
          onConfirm: () {
            Get.back();
            controller.delete(comment);
          },
        );
      case 'report':
        final reason = await showReportDialog(context, title: 'Yorumu bildir');
        if (reason == null) return; // vazgeçildi
        final ok = await controller.report(comment, reason: reason);
        if (ok) {
          Get.snackbar(
            'Bildirildi',
            'Bu yorumu bildirdiğin için teşekkürler.',
            snackPosition: SnackPosition.BOTTOM,
          );
        }
    }
  }

  void _showEditDialog(BuildContext context) {
    final editController = TextEditingController(text: comment.body);
    Get.defaultDialog(
      title: 'Yorumu düzenle',
      titleStyle: const TextStyle(fontWeight: FontWeight.w700),
      content: TextField(
        controller: editController,
        maxLines: 5,
        autofocus: true,
        decoration: const InputDecoration(hintText: 'Yorumun'),
      ),
      textCancel: 'Vazgeç',
      textConfirm: 'Kaydet',
      confirmTextColor: Colors.white,
      buttonColor: AppColors.primary,
      onConfirm: () async {
        final text = editController.text.trim();
        if (text.isEmpty) return;
        Get.back();
        await controller.edit(comment, text);
      },
    );
  }
}

class _LikeButton extends StatelessWidget {
  const _LikeButton({
    required this.liked,
    required this.count,
    required this.onTap,
  });

  final bool liked;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            liked ? Icons.favorite : Icons.favorite_outline,
            size: 16,
            color: liked ? Colors.redAccent : AppColors.textMid,
          ),
          const SizedBox(width: 4),
          Text(
            '$count',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.textMid),
          ),
        ],
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Yanıtlar bölümü
// ---------------------------------------------------------------------------

class _RepliesSection extends StatelessWidget {
  const _RepliesSection({required this.controller, required this.root});

  final CommentsController controller;
  final Comment root;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final expanded = controller.expanded.contains(root.id);
      final list = controller.replies[root.id];
      final loading = controller.loadingReplies.contains(root.id);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (root.replyCount > 0 || expanded) ...[
            InkWell(
              onTap: () => controller.toggleReplies(root),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                child: Row(
                  children: [
                    Icon(
                      expanded
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      expanded
                          ? 'Yanıtları gizle'
                          : '${root.replyCount} yanıtı gör',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (loading) ...[
                      const SizedBox(width: 8),
                      const SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(strokeWidth: 1.5),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
          if (expanded && list != null) ...[
            for (final r in list)
              CommentTile(controller: controller, comment: r, isReply: true),
            if (controller.hasMoreReplies(root.id))
              TextButton(
                onPressed: () => controller.loadReplies(root.id, more: true),
                child: const Text('Daha fazla göster'),
              ),
          ],
        ],
      );
    });
  }
}

// ---------------------------------------------------------------------------
// Composer (alt yazma alanı)
// ---------------------------------------------------------------------------

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.input,
    required this.focus,
  });

  final CommentsController controller;
  final TextEditingController input;
  final FocusNode focus;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final target = controller.replyTarget.value;
      final busy = controller.isBusy.value;

      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Yanıt banner'ı
            if (target != null)
              Container(
                width: double.infinity,
                color: AppColors.primarySoft,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 6,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '@${target.username ?? target.authorName} kullanıcısına yanıt veriyorsun',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: controller.cancelReply,
                      child: const Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: input,
                      focusNode: focus,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Yorumunu yaz...',
                        border: OutlineInputBorder(),
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  busy
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : IconButton.filled(
                          onPressed: _send,
                          icon: const Icon(Icons.send_rounded, size: 18),
                        ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Future<void> _send() async {
    final text = input.text.trim();
    if (text.isEmpty) return;
    final ok = await controller.send(text);
    if (ok) input.clear();
  }
}
