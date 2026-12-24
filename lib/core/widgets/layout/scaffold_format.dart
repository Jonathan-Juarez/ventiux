import 'package:flutter/material.dart';
import '../../theme/app_color.dart';
import '../../theme/app_spacing.dart';
import '../app_icon.dart';
import 'container_format.dart';

// Scaffold base que respeta el fondo raíz y pinta gradiente opaco en rutas apiladas
class ScaffoldFormat extends StatelessWidget {
  final Widget? title;
  final List<Widget>? actions;
  final Widget body;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final bool extendBody;
  final bool showDrawerButton;
  final bool showBackButton;
  final VoidCallback? onDrawerPressed;

  const ScaffoldFormat({
    super.key,
    this.title,
    this.actions,
    required this.body,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.extendBody = false,
    this.showDrawerButton = false,
    this.showBackButton = true,
    this.onDrawerPressed,
  });

  static double bottomPadding(BuildContext context, {double extra = 0}) =>
      MediaQuery.paddingOf(context).bottom + AppSpacing.md + extra;

  @override
  Widget build(BuildContext context) {
    final hasAncestorScaffold = Scaffold.maybeOf(context) != null;
    final canPop =
        showBackButton &&
        !hasAncestorScaffold &&
        (ModalRoute.of(context)?.impliesAppBarDismissal ?? false);

    final Widget? leading = showDrawerButton && onDrawerPressed != null
        ? Center(child: GlassMenuButton(onPressed: onDrawerPressed!))
        : canPop
        ? IconButton(
            tooltip: 'Volver',
            icon: const AppIcon(AppIcons.back, size: 22),
            onPressed: () => Navigator.maybeOf(context)?.maybePop(),
          )
        : null;

    final scaffold = Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: extendBody,
      appBar: (title != null || actions != null || leading != null)
          ? AppBar(
              automaticallyImplyLeading: showBackButton,
              leading: leading,
              leadingWidth: leading != null ? 58 : null,
              title: title,
              actions: actions,
              backgroundColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
            )
          : null,
      body: body,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomNavigationBar,
    );

    if (hasAncestorScaffold) return scaffold;

    // Pinta fondo opaco en rutas apiladas para evitar transparencias al deslizar
    return DecoratedBox(
      decoration: BoxDecoration(gradient: AppColor.backgroundGradient(context)),
      child: scaffold,
    );
  }
}

// Botón circular glass 40x40 para abrir el drawer flotante desde la cabecera
class GlassMenuButton extends StatelessWidget {
  final VoidCallback onPressed;

  const GlassMenuButton({super.key, required this.onPressed});

  static double bottomPadding(BuildContext context, {double extra = 0}) =>
      MediaQuery.paddingOf(context).bottom + AppSpacing.md + extra;

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: GlassSurface(
        width: 40,
        height: 40,
        borderRadius: BorderRadius.circular(20),
        withShadow: false,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: const Center(child: AppIcon(AppIcons.menu, size: 20)),
          ),
        ),
      ),
    );
  }
}
