import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/env.dart';
import '../../core/network/api_client.dart';
import '../extensions/context_x.dart';

class PhotoCredit {
  const PhotoCredit(this.url, this.credit, this.source);
  final String url;
  final String credit;
  final Uri source;

  static PhotoCredit? parse(Map<String, dynamic> json) {
    final source = Uri.tryParse(json['source'] as String? ?? '');
    final image = Uri.tryParse(json['url'] as String? ?? '');
    if (source == null ||
        image == null ||
        source.scheme != 'https' ||
        image.scheme != 'https' ||
        source.host.isEmpty ||
        image.host.isEmpty) {
      return null;
    }
    final credit = [
      json['license'],
      json['author'],
    ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');
    return PhotoCredit(image.toString(), credit, source);
  }
}

class PhotoCatalog {
  PhotoCatalog(List<dynamic> items, this.venueLookup) {
    for (final item in items.whereType<Map<String, dynamic>>()) {
      final photo = PhotoCredit.parse(item);
      if (photo == null) continue;
      for (final name in (item['names'] as List).whereType<String>()) {
        final key = _key(name);
        if (key.isEmpty) continue;
        // Ambiguous aliases must never silently resolve to a different venue.
        if (_entries.containsKey(key) && _entries[key]?.url != photo.url) {
          _entries[key] = null;
        } else {
          _entries[key] = photo;
        }
      }
    }
  }
  final bool venueLookup;
  final _entries = <String, PhotoCredit?>{};
  static String _key(String name) => name.toLowerCase().replaceAll(
    RegExp(r'[\s\p{P}\u064b-\u065f]+', unicode: true),
    '',
  );
  PhotoCredit? match(String name) => _entries[_key(name)];
}

final photoCatalogProvider = FutureProvider<PhotoCatalog>((ref) async {
  if (Env.useMocks) return PhotoCatalog([], false);
  final response = await ref
      .watch(apiClientProvider)
      .get<Map<String, dynamic>>('/places/photos/catalog');
  final data = response.data!['data'] as Map<String, dynamic>;
  return PhotoCatalog(data['photos'] as List, data['venue_lookup'] == true);
});

final _venueProvider = FutureProvider.autoDispose.family<PhotoCredit?, String>((
  ref,
  id,
) async {
  final response = await ref
      .watch(apiClientProvider)
      .get<Map<String, dynamic>>('/places/${Uri.encodeComponent(id)}/photo');
  final photo = response.data!['data']['photo'];
  return photo == null
      ? null
      : PhotoCredit.parse(photo as Map<String, dynamic>);
});

PhotoCredit? _resolve(WidgetRef ref, String name, String? id) {
  final catalog = ref.watch(photoCatalogProvider).value;
  if (catalog == null) return null;
  return catalog.match(name) ??
      (catalog.venueLookup && id != null
          ? ref.watch(_venueProvider(id)).value
          : null);
}

class PlacePhotoSource extends ConsumerWidget {
  const PlacePhotoSource({super.key, required this.name, required this.id});
  final String name;
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = _resolve(ref, name, id);
    if (photo == null) return const SizedBox.shrink();
    return InkWell(
      onTap: () =>
          launchUrl(photo.source, mode: LaunchMode.externalApplication),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          photo.credit,
          style: context.text.labelSmall?.copyWith(
            color: context.palette.link,
            decoration: TextDecoration.underline,
          ),
        ),
      ),
    );
  }
}

class PlacePhoto extends ConsumerWidget {
  const PlacePhoto({
    super.key,
    required this.name,
    required this.id,
    required this.fit,
    required this.fallback,
  });
  final String name;
  final String? id;
  final BoxFit fit;
  final Widget fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = _resolve(ref, name, id);
    if (photo == null) return fallback;
    return Image.network(
      photo.url,
      width: double.infinity,
      height: double.infinity,
      fit: fit,
      cacheWidth: 800,
      semanticLabel: name,
      errorBuilder: (_, _, _) => fallback,
      frameBuilder: (context, image, frame, _) {
        if (frame == null) return fallback;
        return Stack(
          fit: StackFit.expand,
          children: [
            image,
            PositionedDirectional(
              start: 4,
              end: 4,
              bottom: 4,
              child: Align(
                alignment: AlignmentDirectional.bottomStart,
                child: Tooltip(
                  message: photo.credit,
                  child: GestureDetector(
                    onTap: () async {
                      await launchUrl(
                        photo.source,
                        mode: LaunchMode.externalApplication,
                      );
                    },
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(5),
                        color: context.palette.brandSurface.withValues(
                          alpha: 0.86,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 3,
                        ),
                        child: Text(
                          photo.credit,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.labelSmall?.copyWith(
                            color: context.palette.onBrandSurface,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
