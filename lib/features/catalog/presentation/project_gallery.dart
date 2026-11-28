import 'package:flutter/material.dart';
import 'package:inmonode/features/catalog/presentation/project_cover.dart';

/// The header of a project's page (US-57): a gallery of its photographs, or a backdrop with its name and
/// location while it has none. A photograph that is loading or cannot load shows that backdrop too, so the
/// header never shows an empty frame or a broken image.
class ProjectGallery extends StatefulWidget {
  /// The photographs, the cover first.
  final List<String> images;
  final String name;
  final String location;
  final bool soldOut;

  const ProjectGallery({
    super.key,
    required this.images,
    required this.name,
    required this.location,
    this.soldOut = false,
  });

  /// The cover followed by the gallery, each photograph once.
  static List<String> imagesOf(String? cover, List<String> gallery) => [
    ...{
      if (cover != null && cover.isNotEmpty) cover,
      for (final url in gallery)
        if (url.isNotEmpty) url,
    },
  ];

  @override
  State<ProjectGallery> createState() => _ProjectGalleryState();
}

class _ProjectGalleryState extends State<ProjectGallery> {
  final controller = PageController();
  int page = 0;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void go(int target) => controller.animateToPage(
    target,
    duration: const Duration(milliseconds: 300),
    curve: Curves.easeOut,
  );

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    final backdrop = ProjectBackdrop(
      name: widget.name,
      location: widget.location,
    );
    final current = page.clamp(0, images.isEmpty ? 0 : images.length - 1);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (images.isEmpty)
          backdrop
        else
          PageView.builder(
            controller: controller,
            itemCount: images.length,
            onPageChanged: (index) => setState(() => page = index),
            itemBuilder: (context, index) => Semantics(
              label: 'Fotografía ${index + 1} de ${images.length}',
              image: true,
              child: Image.network(
                images[index],
                fit: BoxFit.cover,
                // On Web, image hosts without CORS headers still load through an <img> element.
                webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                errorBuilder: (_, _, _) => backdrop,
                loadingBuilder: (_, child, progress) =>
                    progress == null ? child : backdrop,
              ),
            ),
          ),
        if (images.length > 1) ...[
          Positioned(
            left: 8,
            top: 0,
            bottom: 0,
            child: Center(
              child: IconButton.filledTonal(
                tooltip: 'Fotografía anterior',
                onPressed: current == 0 ? null : () => go(current - 1),
                icon: const Icon(Icons.chevron_left),
              ),
            ),
          ),
          Positioned(
            right: 8,
            top: 0,
            bottom: 0,
            child: Center(
              child: IconButton.filledTonal(
                tooltip: 'Fotografía siguiente',
                onPressed: current == images.length - 1
                    ? null
                    : () => go(current + 1),
                icon: const Icon(Icons.chevron_right),
              ),
            ),
          ),
          Positioned(
            right: 12,
            bottom: 12,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                child: Text(
                  '${current + 1} / ${images.length}',
                  style: Theme.of(context).textTheme.labelMedium
                      ?.copyWith(color: Colors.white),
                ),
              ),
            ),
          ),
        ],
        if (widget.soldOut) ...[
          IgnorePointer(
            child: ColoredBox(color: Colors.black.withValues(alpha: 0.45)),
          ),
          const Positioned(top: 12, left: 12, child: SoldOutLabel()),
        ],
      ],
    );
  }
}

/// Stands in for the photographs of a project that has none (US-57, Scenario 3).
class ProjectBackdrop extends StatelessWidget {
  final String name;
  final String location;
  const ProjectBackdrop({
    super.key,
    required this.name,
    required this.location,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.primaryContainer, colors.tertiaryContainer],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.apartment, size: 32, color: colors.onPrimaryContainer),
            const SizedBox(height: 8),
            Text(
              name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleLarge?.copyWith(
                color: colors.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.place_outlined,
                  size: 16,
                  color: colors.onPrimaryContainer,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    location,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
