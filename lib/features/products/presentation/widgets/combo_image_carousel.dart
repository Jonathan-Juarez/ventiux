import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon.dart';

// Vista previa estática de cartas superpuestas para distinguir combos sin movimiento automático
class ComboStackedPreview extends StatelessWidget {
  final List<String?> imagePaths;

  const ComboStackedPreview({super.key, required this.imagePaths});

  @override
  Widget build(BuildContext context) {
    final valid = imagePaths.whereType<String>().where((p) => p.isNotEmpty).toList();
    if (valid.isEmpty) {
      return ClipRRect(
        borderRadius: AppSpacing.borderSmall,
        child: Container(
          color: AppColor.tonalBg(context),
          child: Center(
            child: AppIcon(AppIcons.layers, size: 34, color: context.colorScheme.primary.withValues(alpha: 0.65)),
          ),
        ),
      );
    }

    if (valid.length == 1) {
      return _CardPhoto(path: valid.first, borderRadius: AppSpacing.borderSmall);
    }

    final backPaths = valid.length >= 3 ? [valid[2], valid[1]] : [valid[1]];
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < backPaths.length; i++)
          Positioned(
            top: i == 0 && backPaths.length == 2 ? 0 : 6,
            bottom: i == 0 && backPaths.length == 2 ? 12 : 6,
            left: i == 0 && backPaths.length == 2 ? 20 : 12,
            right: i == 0 && backPaths.length == 2 ? 0 : 6,
            child: Opacity(
              opacity: i == 0 && backPaths.length == 2 ? 0.65 : 0.85,
              child: _CardPhoto(path: backPaths[i], borderRadius: AppSpacing.borderSmall),
            ),
          ),
        Positioned(
          top: 10,
          bottom: 0,
          left: 0,
          right: backPaths.length == 2 ? 22 : 16,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: AppSpacing.borderSmall,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: context.isDark ? 0.40 : 0.16),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: _CardPhoto(path: valid.first, borderRadius: AppSpacing.borderSmall),
          ),
        ),
      ],
    );
  }
}

// Carrusel manual superpuesto (la foto activa resalta al frente y las vecinas se asoman a los lados)
class ComboDeckCarousel extends StatefulWidget {
  final List<({String label, String? imagePath})> items;

  const ComboDeckCarousel({super.key, required this.items});

  @override
  State<ComboDeckCarousel> createState() => _ComboDeckCarouselState();
}

class _ComboDeckCarouselState extends State<ComboDeckCarousel> {
  late final PageController _controller;
  int _activeIndex = 0;

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: 0.78);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();
    final activeItem = widget.items[_activeIndex.clamp(0, widget.items.length - 1)];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 240,
          child: PageView.builder(
            controller: _controller,
            itemCount: widget.items.length,
            onPageChanged: (i) => setState(() => _activeIndex = i),
            itemBuilder: (_, index) {
              final item = widget.items[index];
              final hasPhoto = item.imagePath != null && item.imagePath!.isNotEmpty;
              return AnimatedBuilder(
                animation: _controller,
                builder: (ctx, child) {
                  var page = _activeIndex.toDouble();
                  if (_controller.hasClients && _controller.position.haveDimensions) {
                    page = _controller.page ?? page;
                  }
                  final distance = (page - index).abs().clamp(0.0, 1.0);
                  final scale = 1.0 - (distance * 0.14);
                  final opacity = 1.0 - (distance * 0.35);
                  return Center(
                    child: Opacity(
                      opacity: opacity,
                      child: Transform.scale(scale: scale, child: child),
                    ),
                  );
                },
                child: AspectRatio(
                  aspectRatio: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: AppSpacing.borderMedium,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: context.isDark ? 0.38 : 0.14),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: hasPhoto
                        ? _CardPhoto(path: item.imagePath!, borderRadius: AppSpacing.borderMedium)
                        : ClipRRect(
                            borderRadius: AppSpacing.borderMedium,
                            child: Container(
                              color: AppColor.tonalBg(context),
                              child: Center(
                                child: AppIcon(AppIcons.food, size: 48, color: context.colorScheme.primary.withValues(alpha: 0.6)),
                              ),
                            ),
                          ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          activeItem.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.textTheme.labelMedium?.copyWith(color: context.colorScheme.onSurface),
        ),
        if (widget.items.length > 1) ...[
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < widget.items.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _activeIndex ? 16 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i == _activeIndex ? context.colorScheme.onSurface : AppColor.tonalBorder(context),
                    borderRadius: AppSpacing.borderPill,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _CardPhoto extends StatelessWidget {
  final String path;
  final BorderRadius borderRadius;

  const _CardPhoto({required this.path, required this.borderRadius});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        border: Border.all(color: AppColor.glassStroke(context), width: 1.5),
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Image.file(
          File(path),
          cacheWidth: 400,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(color: AppColor.tonalBg(context)),
        ),
      ),
    );
  }
}
