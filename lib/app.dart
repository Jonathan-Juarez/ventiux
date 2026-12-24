import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_color.dart';
import 'core/theme/app_theme_controller.dart';
import 'core/theme/global_theme.dart';
import 'core/theme/theme_reveal_overlay.dart';
import 'core/widgets/navigation/main_navigation_screen.dart';

class _SmoothScrollBehavior extends ScrollBehavior {
  const _SmoothScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) => const BouncingScrollPhysics();

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;
}

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

// Raíz de la aplicación con fondo global único, temas dinámicos y transición circular
class MainApp extends ConsumerWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final glassBlurEnabled = ref.watch(glassBlurProvider);

    return ThemeRevealOverlay(
      child: MaterialApp(
        navigatorKey: rootNavigatorKey,
        title: 'Ventiux',
        debugShowCheckedModeBanner: false,
        theme: GlobalTheme.light(),
        darkTheme: GlobalTheme.dark(),
        themeMode: themeMode,
        scrollBehavior: const _SmoothScrollBehavior(),
        builder: (context, child) {
          final isDark = context.isDark;
          if (!glassBlurEnabled) {
            return ColoredBox(
              color: isDark ? const Color(0xFF0A140E) : const Color(0xFFE1E7E6),
              child: child ?? const SizedBox.shrink(),
            );
          }
          final accent = AppColor.accent(context);
          return DecoratedBox(
            decoration: BoxDecoration(gradient: AppColor.backgroundGradient(context)),
            child: Stack(
              fit: StackFit.expand,
              children: [
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(-0.8, -0.9),
                        radius: 1.2,
                        colors: [accent.withValues(alpha: isDark ? 0.10 : 0.08), Colors.transparent],
                      ),
                    ),
                  ),
                ),
                ?child,
              ],
            ),
          );
        },
        home: const MainNavigationScreen(),
      ),
    );
  }
}
