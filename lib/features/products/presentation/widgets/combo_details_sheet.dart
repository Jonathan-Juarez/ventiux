import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/controls/app_more_menu.dart';
import '../../../../core/widgets/display/status_indicator.dart';
import '../../../../core/widgets/overlays/bottom_sheet_format.dart';
import '../../domain/entities/combo.dart';
import '../../domain/entities/product.dart';
import 'combo_image_carousel.dart';

// Ficha limpia de detalles del combo con carrusel manual superpuesto
class ComboDetailsSheet {
  static Future<void> show({
    required BuildContext context,
    required Combo combo,
    required Map<int, Product> productsById,
    required NumberFormat currencyFormatter,
    VoidCallback? onEdit,
    VoidCallback? onDelete,
  }) {
    final deckItems = combo.items
        .map((i) {
          final p = productsById[i.productId];
          return (label: '${i.quantity}x ${p?.name ?? "Producto eliminado"}', imagePath: p?.imagePath);
        })
        .toList();
    final available = combo.availableStock(productsById);
    final regularPrice = combo.regularPrice(productsById);
    final savings = combo.savings(productsById);
    final menu = (onEdit == null && onDelete == null)
        ? null
        : AppMoreMenu(
            tooltip: 'Opciones de combo',
            onSelected: (val) {
              Navigator.pop(context);
              if (val == 'edit') onEdit?.call();
              if (val == 'delete') onDelete?.call();
            },
            items: [
              if (onEdit != null) const AppMoreMenuItem(value: 'edit', label: 'Editar combo', icon: AppIcons.edit),
              if (onDelete != null) const AppMoreMenuItem(value: 'delete', label: 'Eliminar combo', icon: AppIcons.delete, isDanger: true),
            ],
          );

    return BottomSheetFormat.show(
      context: context,
      title: combo.name,
      subtitle: 'Combo · ${combo.items.length} productos',
      headerAction: menu,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ComboDeckCarousel(items: deckItems),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Precio del combo', style: ctx.textTheme.labelSmall),
                    Text(
                      currencyFormatter.format(combo.salePrice),
                      style: ctx.textTheme.headlineSmall?.copyWith(color: ctx.colorScheme.onSurface),
                    ),
                    if (savings > 0)
                      Text(
                        'Normal ${currencyFormatter.format(regularPrice)} · Descuento ${currencyFormatter.format(savings)}',
                        style: ctx.textTheme.labelSmall?.copyWith(color: AppColor.activeDot(ctx), fontWeight: FontWeight.w600),
                      ),
                  ],
                ),
              ),
              StatusIndicator(
                label: available <= 0 ? 'Agotado' : '$available disp.',
                dotColor: available <= 0 ? AppColor.closedDot(ctx) : AppColor.activeDot(ctx),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Divider(color: AppColor.divider(ctx)),
          const SizedBox(height: AppSpacing.xs),
          Text('Incluye', style: ctx.textTheme.labelMedium),
          const SizedBox(height: AppSpacing.xxs),
          for (final item in combo.items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '${item.quantity}x ${productsById[item.productId]?.name ?? "Producto eliminado"}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ctx.textTheme.bodyMedium,
                    ),
                  ),
                  if (productsById[item.productId] != null)
                    Text(
                      currencyFormatter.format(productsById[item.productId]!.salePrice * item.quantity),
                      style: ctx.textTheme.bodySmall,
                    ),
                ],
              ),
            ),
          if (combo.description.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Divider(color: AppColor.divider(ctx)),
            const SizedBox(height: AppSpacing.xs),
            Text('Detalles', style: ctx.textTheme.labelMedium),
            const SizedBox(height: AppSpacing.xxs),
            Text(combo.description.trim(), style: ctx.textTheme.bodyMedium),
          ],
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}
