import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/app_color.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme_controller.dart';
import '../app_icon.dart';
import '../controls/press_scale.dart';
import '../layout/container_format.dart';
import 'bottom_bar_format.dart';

// Barra lateral colapsable glass con scroll seguro y cabecera sin desbordamiento
class SideBarFormat extends ConsumerWidget {
  final List<NavItem> items;
  final int currentIndex;
  final ValueChanged<int> onChanged;
  final bool isCollapsed;
  final VoidCallback onToggleCollapse;

  const SideBarFormat({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onChanged,
    required this.isCollapsed,
    required this.onToggleCollapse,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glassEnabled = ref.watch(glassBlurProvider);
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final width = isCollapsed ? 76.0 : 240.0;

    return SafeArea(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        width: width,
        margin: const EdgeInsets.fromLTRB(AppSpacing.sm, AppSpacing.sm, 0, AppSpacing.sm),
        child: RepaintBoundary(
          child: ClipRRect(
            borderRadius: AppSpacing.borderLarge,
            child: GlassSurface(
              padding: const EdgeInsets.all(AppSpacing.sm),
              borderRadius: AppSpacing.borderLarge,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final showExpanded = constraints.maxWidth >= 140;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Al colapsar o durante la transición estrecha se muestra solo el botón de expansión
                      if (!showExpanded)
                        Center(
                          child: PressScale(
                            scale: 0.90,
                            child: IconButton(
                              tooltip: 'Expandir menú',
                              icon: const AppIcon(AppIcons.sidebar, size: 20),
                              onPressed: onToggleCollapse,
                            ),
                          ),
                        )
                      else
                        Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: AppColor.navActiveBg(context),
                              borderRadius: AppSpacing.borderSmall,
                              border: Border.all(color: AppColor.navActiveBorder(context)),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Image.asset(
                                context.isDark ? 'assets/ventiux_dark.png' : 'assets/ventiux_light.png',
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              'Ventiux',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.textTheme.titleMedium,
                            ),
                          ),
                          PressScale(
                            scale: 0.90,
                            child: IconButton(
                              tooltip: 'Contraer menú',
                              icon: const AppIcon(AppIcons.sidebar, size: 18),
                              onPressed: onToggleCollapse,
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: AppSpacing.md),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Stack(
                          children: [
                            AnimatedPositioned(
                              duration: disableAnim ? Duration.zero : const Duration(milliseconds: 280),
                              curve: Curves.easeOutCubic,
                              left: 0,
                              right: 0,
                              top: currentIndex * 52.0,
                              height: 46,
                              child: Container(
                                decoration: AppColor.navActiveDecoration(context, glassEnabled: glassEnabled),
                              ),
                            ),
                            Column(
                              children: [
                                for (var i = 0; i < items.length; i++)
                                  SizedBox(
                                    height: 52,
                                    child: Padding(
                                      padding: const EdgeInsets.only(bottom: 6),
                                      child: Tooltip(
                                        message: isCollapsed ? items[i].label : '',
                                        child: PressScale(
                                          scale: 0.97,
                                          enabled: i != currentIndex,
                                          child: InkWell(
                                            borderRadius: AppSpacing.borderPill,
                                            splashColor: Colors.transparent,
                                            highlightColor: Colors.transparent,
                                            onTap: () => onChanged(i),
                                            child: Padding(
                                            padding: EdgeInsets.symmetric(horizontal: showExpanded ? AppSpacing.md : 0),
                                            child: Row(
                                              mainAxisAlignment: showExpanded ? MainAxisAlignment.start : MainAxisAlignment.center,
                                              children: [
                                                AppIcon(
                                                  items[i].icon,
                                                  size: 20,
                                                  color: i == currentIndex
                                                      ? AppColor.navActiveFg(context)
                                                      : context.colorScheme.onSurfaceVariant,
                                                ),
                                                if (showExpanded) ...[
                                                  const SizedBox(width: AppSpacing.sm),
                                                  Expanded(
                                                    child: Text(
                                                      items[i].label,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: context.textTheme.labelLarge?.copyWith(
                                                        color: i == currentIndex
                                                            ? AppColor.navActiveFg(context)
                                                            : context.colorScheme.onSurfaceVariant,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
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
