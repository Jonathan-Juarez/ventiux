import 'package:flutter/material.dart';
import '../../theme/app_color.dart';
import '../../theme/app_spacing.dart';
import '../controls/button_format.dart';
import '../layout/container_format.dart';

// Diálogo glass central reservado para confirmaciones explícitas y avisos
class DialogFormat {
  static Future<bool?> confirm({
    required BuildContext context,
    required String title,
    required String message,
    required String confirmLabel,
    required String cancelLabel,
    bool isDanger = false,
  }) {
    return showDialog<bool>(
      context: context,
      barrierColor: AppColor.glassBarrierColor(context),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: ClipRRect(
          borderRadius: AppSpacing.borderLarge,
          child: GlassSurface(
            padding: const EdgeInsets.all(AppSpacing.lg),
            borderRadius: AppSpacing.borderLarge,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title, style: ctx.textTheme.titleLarge),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  message,
                  style: ctx.textTheme.bodyMedium?.copyWith(color: ctx.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: ButtonFormat(
                        label: cancelLabel,
                        variant: ButtonFormatVariant.secondary,
                        onPressed: () => Navigator.pop(ctx, false),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: ButtonFormat(
                        label: confirmLabel,
                        variant: isDanger ? ButtonFormatVariant.danger : ButtonFormatVariant.primary,
                        onPressed: () => Navigator.pop(ctx, true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Future<void> info({
    required BuildContext context,
    required String title,
    required String message,
    required String actionLabel,
  }) {
    return showDialog<void>(
      context: context,
      barrierColor: AppColor.glassBarrierColor(context),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: ClipRRect(
          borderRadius: AppSpacing.borderLarge,
          child: GlassSurface(
            padding: const EdgeInsets.all(AppSpacing.lg),
            borderRadius: AppSpacing.borderLarge,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title, style: ctx.textTheme.titleLarge),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  message,
                  style: ctx.textTheme.bodyMedium?.copyWith(color: ctx.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: AppSpacing.lg),
                ButtonFormat(
                  label: actionLabel,
                  isExpanded: true,
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
