import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/controls/app_more_menu.dart';
import '../../../../core/widgets/display/status_indicator.dart';
import '../../../../core/widgets/overlays/bottom_sheet_format.dart';
import '../../domain/entities/product.dart';

// Ficha limpia de detalles del producto ideal para tomar captura y compartir
class ProductDetailsSheet {
  static Future<void> show({
    required BuildContext context,
    required Product product,
    required NumberFormat currencyFormatter,
    VoidCallback? onEdit,
    VoidCallback? onDelete,
  }) {
    final hasImage = product.imagePath != null && product.imagePath!.isNotEmpty;
    final isOutOfStock = product.stock <= 0;
    final menu = (onEdit == null && onDelete == null)
        ? null
        : AppMoreMenu(
            tooltip: 'Opciones de producto',
            onSelected: (val) {
              Navigator.pop(context);
              if (val == 'edit') onEdit?.call();
              if (val == 'delete') onDelete?.call();
            },
            items: [
              if (onEdit != null) const AppMoreMenuItem(value: 'edit', label: 'Editar producto', icon: AppIcons.edit),
              if (onDelete != null) const AppMoreMenuItem(value: 'delete', label: 'Eliminar producto', icon: AppIcons.delete, isDanger: true),
            ],
          );

    return BottomSheetFormat.show(
      context: context,
      title: product.name,
      subtitle: product.category,
      headerAction: menu,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: AppSpacing.borderMedium,
              child: hasImage
                  ? Image.file(
                      File(product.imagePath!),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const _DetailPlaceholder(),
                    )
                  : const _DetailPlaceholder(),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Precio', style: ctx.textTheme.labelSmall),
                    Text(
                      currencyFormatter.format(product.salePrice),
                      style: ctx.textTheme.headlineSmall?.copyWith(color: ctx.colorScheme.onSurface),
                    ),
                    if (product.hasBundle)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          'Paquete: ${product.bundleQuantity} ${product.unit} por ${currencyFormatter.format(product.bundlePrice)}',
                          style: ctx.textTheme.labelMedium?.copyWith(color: AppColor.activeDot(ctx)),
                        ),
                      ),
                  ],
                ),
              ),
              StatusIndicator(
                label: isOutOfStock ? 'Agotado' : '${product.stock} ${product.unit}',
                dotColor: isOutOfStock ? AppColor.closedDot(ctx) : AppColor.activeDot(ctx),
              ),
            ],
          ),
          if (product.description.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Divider(color: AppColor.divider(ctx)),
            const SizedBox(height: AppSpacing.sm),
            Text('Detalles', style: ctx.textTheme.labelMedium),
            const SizedBox(height: AppSpacing.xxs),
            Text(product.description.trim(), style: ctx.textTheme.bodyMedium),
          ],
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}

class _DetailPlaceholder extends StatelessWidget {
  const _DetailPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColor.tonalBg(context),
      child: Center(
        child: AppIcon(AppIcons.food, size: 56, color: context.colorScheme.primary.withValues(alpha: 0.6)),
      ),
    );
  }
}
