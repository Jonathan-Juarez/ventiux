import 'package:flutter/material.dart';
import '../../theme/app_color.dart';
import '../../theme/app_spacing.dart';
import '../app_icon.dart';
import '../controls/press_scale.dart';
import '../layout/container_format.dart';

// Hoja inferior glass con altura máxima, cabecera fija y cuerpo desplazable
class BottomSheetFormat {
  static Future<T?> show<T>({
    required BuildContext context,
    required String title,
    String? subtitle,
    Widget? headerAction,
    required WidgetBuilder builder,
  }) {
    // Libera el foco previo para evitar que el teclado reaparezca desde pestañas ocultas
    FocusManager.instance.primaryFocus?.unfocus();
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      enableDrag: true,
      isDismissible: true,
      backgroundColor: Colors.transparent,
      barrierColor: AppColor.glassBarrierColor(context),
      builder: (ctx) {
        final media = MediaQuery.of(ctx);
        final bottomInset = media.viewInsets.bottom;
        final maxHeight = media.size.height * 0.85;

        return Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusLg)),
              child: GlassSurface(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusLg)),
                child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Cabecera fija para mantener siempre accesible el cierre
                        Padding(
                          padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, 0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Center(
                                child: Container(
                                  width: 36,
                                  height: 4,
                                  margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                                  decoration: BoxDecoration(
                                    color: ctx.colorScheme.onSurface.withValues(alpha: 0.22),
                                    borderRadius: AppSpacing.borderPill,
                                  ),
                                ),
                              ),
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(title, style: ctx.textTheme.titleLarge),
                                        if (subtitle != null)
                                          Text(
                                            subtitle,
                                            style: ctx.textTheme.bodySmall?.copyWith(
                                              color: ctx.colorScheme.primary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  ?headerAction,
                                  PressScale(
                                    scale: 0.90,
                                    child: IconButton(
                                      tooltip: 'Cerrar panel',
                                      icon: const AppIcon(AppIcons.close, size: 20),
                                      onPressed: () => Navigator.pop(ctx),
                                    ),
                                  ),
                                ],
                              ),
                              Divider(height: AppSpacing.md, color: AppColor.divider(ctx)),
                            ],
                          ),
                        ),
                        Flexible(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.md),
                            child: builder(ctx),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ),
        );
      },
    );
  }
}
