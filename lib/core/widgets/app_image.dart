import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Ağ görselleri için birleşik, önbellekli yükleyici.
///
/// [Image.network] yerine her yerde bunu kullan:
/// - **Bellek + disk önbelleği** (cached_network_image): aynı poster bir kez
///   indirilir; uygulama yeniden açıldığında diskten okunur, mobil veri
///   tasarrufu sağlar.
/// - Yüklenirken yumuşak yüzey rengi, geldikçe kısa fade-in.
/// - Hata durumunda [fallback] gösterilir; verilmemişse nötr ikon.
/// - [memCacheWidth] verilirse çözücü görsel bellekte küçültülür
///   (uzun listelerde bellek kullanımını belirgin düşürür).
class AppImage extends StatelessWidget {
  const AppImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.memCacheWidth,
    this.fallback,
  });

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final AlignmentGeometry alignment;

  /// Bellekte tutulacak maksimum genişlik (piksel). Küçük kartlar için ver.
  final int? memCacheWidth;

  /// Yükleme başarısız olursa gösterilecek widget.
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    return CachedNetworkImage(
      imageUrl: url,
      width: width,
      height: height,
      fit: fit,
      alignment: alignment.resolve(
        Directionality.maybeOf(context) ?? TextDirection.ltr,
      ),
      memCacheWidth: memCacheWidth,
      fadeInDuration: const Duration(milliseconds: 250),
      fadeOutDuration: Duration.zero,
      placeholder: (_, _) => const _ImagePlaceholder(),
      errorWidget: (_, _, _) => fallback ?? const _ImageFallback(),
    );
  }
}

/// Dairesel avatarlar için önbellekli görüntü sağlayıcı.
///
/// `CircleAvatar(backgroundImage: avatarProvider(profile.avatarUrl), ...)`
/// biçiminde kullanılır; adres yoksa null döner ve CircleAvatar child'ını
/// (harf / ikon) gösterir.
ImageProvider<Object>? avatarProvider(String? url) =>
    url == null || url.isEmpty ? null : CachedNetworkImageProvider(url);

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(color: AppColors.surfaceHigh);
  }
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.surfaceHigh,
      child: Center(
        child: Icon(
          Icons.image_outlined,
          color: AppColors.textMid,
          size: 28,
        ),
      ),
    );
  }
}
