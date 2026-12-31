import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/controls/app_more_menu.dart';
import '../../../../core/widgets/controls/press_scale.dart';
import '../../../../core/widgets/layout/container_format.dart';
import '../../../../core/widgets/overlays/snack_bar_format.dart';
import '../../domain/entities/product.dart';

// Tarjeta cuadrada estilo libro: tocar abre detalles, botones + / − gestionan el carrito
class ProductTileWidget extends StatelessWidget {
  final Product product;
  final int inCartQty;
  final NumberFormat currencyFormatter;
  final bool isJornadaFinalizada;
  final VoidCallback onViewDetails;
  final VoidCallback onAdd;
  final VoidCallback onDecrease;
  final VoidCallback onAdjustStock;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const ProductTileWidget({
    super.key,
    required this.product,
    required this.inCartQty,
    required this.currencyFormatter,
    this.isJornadaFinalizada = false,
    required this.onViewDetails,
    required this.onAdd,
    required this.onDecrease,
    required this.onAdjustStock,
    required this.onEdit,
    required this.onDelete,
  });

  void _handleAddTap(BuildContext context) {
    if (isJornadaFinalizada) {
      SnackBarFormat().show(context, 'Esta jornada está finalizada. Cambia su estado para agregar productos.', isError: true);
      return;
    }
    HapticFeedback.lightImpact();
    onAdd();
  }

  @override
  Widget build(BuildContext context) {
    final availableStock = product.stock - inCartQty;
    final isOutOfStock = availableStock <= 0;
    final isOrder = inCartQty > product.stock;
    final hasImage = product.imagePath != null && product.imagePath!.isNotEmpty;

    return ContainerFormat(
      borderColor: inCartQty > 0
          ? AppColor.navActiveBorder(context)
          : (product.stock <= 0 ? AppColor.closedDot(context).withValues(alpha: 0.45) : null),
      padding: const EdgeInsets.all(AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: Stack(
              fit: StackFit.expand,
              children: [
                GestureDetector(
                  onTap: onViewDetails,
                  child: ClipRRect(
                    borderRadius: AppSpacing.borderSmall,
                    child: hasImage
                        ? Image.file(
                            File(product.imagePath!),
                            cacheWidth: 400,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const _ImagePlaceholder(),
                          )
                        : const _ImagePlaceholder(),
                  ),
                ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: AppMoreMenu(
                    tooltip: 'Opciones de producto',
                    onSelected: (val) {
                      if (val == 'stock') onAdjustStock();
                      if (val == 'edit') onEdit();
                      if (val == 'delete') onDelete();
                    },
                    items: const [
                      AppMoreMenuItem(value: 'stock', label: 'Gestionar stock', icon: AppIcons.layers),
                      AppMoreMenuItem(value: 'edit', label: 'Editar producto', icon: AppIcons.edit),
                      AppMoreMenuItem(value: 'delete', label: 'Eliminar producto', icon: AppIcons.delete, isDanger: true),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            product.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.titleSmall,
          ),
          Text(
            product.category,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Divider(height: 8, color: AppColor.divider(context)),
          const SizedBox(height: 2),
          Text(
            currencyFormatter.format(product.salePrice),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.titleSmall?.copyWith(color: context.colorScheme.onSurface),
          ),
          Text(
            isOrder
                ? 'Como pedido'
                : (isOutOfStock
                    ? 'Sin stock'
                    : '$availableStock ${product.unit == 'unidad' ? (availableStock == 1 ? 'unidad' : 'unidades') : product.unit}'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.labelSmall?.copyWith(
              color: isOrder
                  ? AppColor.orderDot(context)
                  : (isOutOfStock ? AppColor.closedDot(context) : context.colorScheme.onSurfaceVariant),
              fontWeight: (isOrder || isOutOfStock) ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
          SizedBox(
            height: 16 * MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.8),
            child: product.hasBundle
                ? Text(
                    'Paquete: ${product.bundleQuantity}× ${currencyFormatter.format(product.bundlePrice)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.labelSmall?.copyWith(color: AppColor.activeDot(context), fontWeight: FontWeight.w600),
                  )
                : null,
          ),
          const Spacer(),
          const SizedBox(height: 4),
          // Botón tonal neutro cuando no está en carrito y controles − / + al agregar
          if (inCartQty == 0)
            PressScale(
              child: SizedBox(
                height: 36,
                child: Material(
                  color: AppColor.tonalBg(context),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppSpacing.borderPill,
                    side: BorderSide(color: AppColor.tonalBorder(context)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _handleAddTap(context),
                    child: Center(
                      child: Text(
                        isOutOfStock ? 'Crear pedido' : 'Agregar',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.labelMedium?.copyWith(
                          color: isJornadaFinalizada
                              ? context.colorScheme.onSurfaceVariant.withValues(alpha: 0.45)
                              : context.colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _StepButton(
                  key: const ValueKey('minus'),
                  tooltip: 'Quitar una unidad',
                  icon: AppIcons.minus,
                  color: context.colorScheme.error,
                  bgColor: AppColor.tonalBg(context),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    onDecrease();
                  },
                ),
                Text(
                  '$inCartQty',
                  style: context.textTheme.titleSmall?.copyWith(
                    color: isOrder ? AppColor.orderDot(context) : AppColor.navActiveFg(context),
                  ),
                ),
                _StepButton(
                  key: const ValueKey('plus'),
                  tooltip: isOutOfStock ? 'Agregar como pedido' : 'Agregar una unidad',
                  icon: AppIcons.plus,
                  color: isJornadaFinalizada
                      ? context.colorScheme.onSurfaceVariant.withValues(alpha: 0.45)
                      : context.colorScheme.onSurface,
                  bgColor: AppColor.tonalBg(context),
                  onPressed: () => _handleAddTap(context),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final VoidCallback onPressed;

  const _StepButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: PressScale(
        scale: 0.90,
        child: Material(
          color: bgColor,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox(
              width: 38,
              height: 38,
              child: Center(child: AppIcon(icon, size: 18, color: color)),
            ),
          ),
        ),
      ),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColor.tonalBg(context),
      child: Center(
        child: AppIcon(AppIcons.food, size: 32, color: context.colorScheme.primary.withValues(alpha: 0.65)),
      ),
    );
  }
}
