import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/app_color.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme_controller.dart';
import '../app_icon.dart';
import '../controls/press_scale.dart';
import '../layout/container_format.dart';

class NavItem {
  final String label;
  final IconData icon;
  const NavItem({required this.label, required this.icon});
}

// Barra inferior flotante en cápsula glass con indicador activo deslizante
class BottomBarFormat extends ConsumerWidget {
  final List<NavItem> items;
  final int currentIndex;
  final ValueChanged<int> onChanged;

  const BottomBarFormat({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glassEnabled = ref.watch(glassBlurProvider);
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.sm,
          0,
          AppSpacing.sm,
          AppSpacing.sm,
        ),
        child: RepaintBoundary(
          child: ClipRRect(
            borderRadius: AppSpacing.borderPill,
            child: GlassSurface(
              height: 62,
              padding: const EdgeInsets.all(4),
              borderRadius: AppSpacing.borderPill,
              child: LayoutBuilder(
                builder: (ctx, constraints) {
                  final itemWidth = constraints.maxWidth / items.length;
                  final isCompact = items.length >= 4;
                  return Stack(
                    children: [
                      AnimatedPositioned(
                        duration: disableAnim ? Duration.zero : const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                        left: currentIndex * itemWidth,
                        top: 0,
                        bottom: 0,
                        width: itemWidth,
                        child: Container(
                          decoration: AppColor.navActiveDecoration(ctx, glassEnabled: glassEnabled),
                        ),
                      ),
                      Row(
                        children: [
                          for (var i = 0; i < items.length; i++)
                            Expanded(
                              child: PressScale(
                                scale: 0.90,
                                enabled: i != currentIndex,
                                child: InkWell(
                                  borderRadius: AppSpacing.borderPill,
                                  splashColor: Colors.transparent,
                                  highlightColor: Colors.transparent,
                                  onTap: () => onChanged(i),
                                  child: Center(
                                  child: isCompact
                                      ? Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            AppIcon(
                                              items[i].icon,
                                              size: 19,
                                              color: i == currentIndex
                                                  ? AppColor.navActiveFg(ctx)
                                                  : ctx
                                                        .colorScheme
                                                        .onSurfaceVariant,
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              items[i].label,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: ctx.textTheme.labelSmall
                                                  ?.copyWith(
                                                    fontSize: 10.5,
                                                    color: i == currentIndex
                                                        ? AppColor.navActiveFg(
                                                            ctx,
                                                          )
                                                        : ctx
                                                              .colorScheme
                                                              .onSurfaceVariant,
                                                  ),
                                            ),
                                          ],
                                        )
                                      : Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            AppIcon(
                                              items[i].icon,
                                              size: 20,
                                              color: i == currentIndex
                                                  ? AppColor.navActiveFg(ctx)
                                                  : ctx
                                                        .colorScheme
                                                        .onSurfaceVariant,
                                            ),
                                            const SizedBox(
                                              width: AppSpacing.xs,
                                            ),
                                            Flexible(
                                              child: Text(
                                                items[i].label,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: ctx.textTheme.labelLarge
                                                    ?.copyWith(
                                                      fontSize: 13,
                                                      color: i == currentIndex
                                                          ? AppColor.navActiveFg(
                                                              ctx,
                                                            )
                                                          : ctx
                                                                .colorScheme
                                                                .onSurfaceVariant,
                                                    ),
                                              ),
                                            ),
                                          ],
                                        ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
