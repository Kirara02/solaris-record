import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/app_image_cache.dart';
import '../../info/domain/item_info.dart';
import '../domain/pool_type.dart';

/// The tide a convene is paid with, as encore.moe's item icon: Radiant Tide
/// for the featured resonator convene, Forging Tide for the featured weapon
/// one and Lustrous Tide for the standard ones. Null for the pools whose tide
/// is not known (beginner, New Voyage, collab, Reverb).
String? poolTideIconUrl(PoolType pool) {
  final file = switch (pool) {
    PoolType.featuredResonator => 'T_IconA_jzmy_UI',
    PoolType.featuredWeapon => 'T_IconA_jzmy_01_UI',
    PoolType.standardResonator || PoolType.standardWeapon => 'T_IconA_qpmy_UI',
    _ => null,
  };
  return file == null
      ? null
      : encoreAssetUrl('/Game/Aki/UI/UIResources/Common/Image/IconA/$file');
}

/// The tide icon of [pool], or nothing where there is none.
class PoolIcon extends StatelessWidget {
  const PoolIcon(this.pool, {super.key, this.size = 24});

  final PoolType pool;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = poolTideIconUrl(pool);
    if (url == null) return const SizedBox.shrink();
    return SizedBox(
      width: size,
      height: size,
      child: CachedNetworkImage(
        cacheManager: AppImageCache.instance,
        imageRenderMethodForWeb: .HttpGet,
        imageUrl: url,
        memCacheWidth: (size * 3).round(),
        fadeInDuration: Duration.zero,
        placeholder: (_, _) => const SizedBox.shrink(),
        errorWidget: (_, _, _) => const SizedBox.shrink(),
      ),
    );
  }
}

/// Astrite, as encore.moe's item icon (item id 3).
const _astriteIconUrl =
    'https://api-v2.encore.moe/resource/Data/Game/Aki/UI/UIResources/'
    'Common/Image/IconA/T_IconA_zcpq_UI.webp';

/// The Astrite icon, for amounts of Astrite.
class AstriteIcon extends StatelessWidget {
  const AstriteIcon({super.key, this.size = 22});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CachedNetworkImage(
      cacheManager: AppImageCache.instance,
      imageRenderMethodForWeb: .HttpGet,
      imageUrl: _astriteIconUrl,
      memCacheWidth: (size * 3).round(),
      fadeInDuration: Duration.zero,
      placeholder: (_, _) => const SizedBox.shrink(),
      errorWidget: (_, _, _) => const SizedBox.shrink(),
    ),
  );
}
