import 'package:material_ui/material_ui.dart';

import '../../core/assets/app_images.dart';
import '../extensions/context_x.dart';

/// The round SYENU crest (Nile, temple and felucca) on its own.
class BrandCrest extends StatelessWidget {
  const BrandCrest({super.key, this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return Image.asset(
      AppImages.brandCrest,
      width: size,
      height: size,
      cacheWidth: (size * dpr).ceil(),
      excludeFromSemantics: true,
      // Never shows a broken image: the brand name next to it still reads.
      errorBuilder: (_, _, _) => SizedBox.square(dimension: size),
    );
  }
}

/// The SYENU mark: the crest and the wordmark.
/// [onDark] is used on photos (white wordmark); otherwise navy.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.onDark = false, this.size = 28});

  final bool onDark;
  final double size;

  @override
  Widget build(BuildContext context) {
    final word = onDark ? context.colors.onPrimary : context.colors.primary;

    return Semantics(
      label: context.l10n.brandName,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          BrandCrest(size: size),
          SizedBox(width: size * 0.36),
          Flexible(
            child: Text(
              context.l10n.brandName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.titleMedium?.copyWith(
                color: word,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.6,
                fontSize: size * 0.56,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
