import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/app_color.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_theme_controller.dart';
import '../controls/press_scale.dart';

// Contenedor glass reutilizable sin BackdropFilter para mantener fluidez en listas
class ContainerFormat extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final BorderRadius? borderRadius;
  final VoidCallback? onTap;
  final Color? borderColor;
  final double? borderWidth;
  final bool withShadow;

  const ContainerFormat({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius,
    this.onTap,
    this.borderColor,
    this.borderWidth,
    this.withShadow = false,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? AppSpacing.borderMedium;
    final content = padding != null ? Padding(padding: padding!, child: child) : child;

    final card = Container(
      margin: margin,
      clipBehavior: Clip.antiAlias,
      decoration: AppColor.glassDecoration(
        context,
        borderRadius: radius,
        borderColor: borderColor,
        borderWidth: borderWidth,
        withShadow: withShadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: onTap != null ? InkWell(onTap: onTap, child: content) : content,
      ),
    );
    return onTap != null ? PressScale(child: card) : card;
  }
}

// Superficie glass con desenfoque opcional gobernado por el modo ligero global
class GlassSurface extends ConsumerWidget {
  final Widget child;
  final BorderRadius? borderRadius;
  final Color? borderColor;
  final double? borderWidth;
  final EdgeInsetsGeometry? padding;
  final double? width;
  final double? height;
  final bool withShadow;

  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius,
    this.borderColor,
    this.borderWidth,
    this.padding,
    this.width,
    this.height,
    this.withShadow = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blurEnabled = ref.watch(glassBlurProvider);
    final container = Container(
      width: width,
      height: height,
      padding: padding,
      decoration: AppColor.glassDecoration(
        context,
        borderRadius: borderRadius,
        borderColor: borderColor,
        borderWidth: borderWidth,
        withShadow: withShadow,
        solidFallback: !blurEnabled,
      ),
      child: child,
    );
    if (!blurEnabled) return container;
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: AppColor.glassBlur, sigmaY: AppColor.glassBlur),
      child: container,
    );
  }
}
