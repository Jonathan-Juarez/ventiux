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
import '../../domain/entities/combo.dart';
import '../../domain/entities/product.dart';
import 'combo_image_carousel.dart';

// Tarjeta cuadrada de combo con soporte para pedidos cuando falta stock
class ComboTileWidget extends StatelessWidget {
  final Combo combo;
  final Map<int, Product> productsById;
  final Map<int, int> reservedByProduct;
  final int appliedInCartCount;
  final NumberFormat currencyFormatter;
  final bool isJornadaFinalizada;
  final VoidCallback onViewDetails;
  final VoidCallback onAddCombo;
  final VoidCallback onRemoveCombo;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const ComboTileWidget({
    super.key,
    required this.combo,
    required this.productsById,
    required this.reservedByProduct,
    this.appliedInCartCount = 0,
    required this.currencyFormatter,
    this.isJornadaFinalizada = false,
    required this.onViewDetails,
    required this.onAddCombo,
    required this.onRemoveCombo,
    required this.onEdit,
    required this.onDelete,
  });

  void _handleAddTap(BuildContext context, bool isComplete) {
    if (isJornadaFinalizada) {
      SnackBarFormat().show(context, 'Esta jornada está finalizada.', isError: true);
      return;
    }
    if (!isComplete) {
      SnackBarFormat().show(context, 'Este combo tiene productos eliminados.', isError: true);
      return;
    }
    HapticFeedback.lightImpact();
    onAddCombo();
  }

  @override
  Widget build(BuildContext context) {
    final available = combo.availableStock(productsById, reservedByProduct: reservedByProduct);
    final isComplete = combo.isCompleteIn(productsById);
    final isOutOfStock = available <= 0;
    final isOrder = appliedInCartCount > 0 &&
        combo.items.any((ci) => (reservedByProduct[ci.productId] ?? 0) > (productsById[ci.productId]?.stock ?? 0));
    final savings = combo.savings(productsById);
    final imagePaths = combo.items.map((i) => productsById[i.productId]?.imagePath).toList();

    return ContainerFormat(
      borderColor: appliedInCartCount > 0
          ? AppColor.activeDot(context).withValues(alpha: 0.5)
          : ((!isComplete || isOutOfStock) ? AppColor.closedDot(context).withValues(alpha: 0.4) : null),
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
                  child: ComboStackedPreview(imagePaths: imagePaths),
                ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: AppMoreMenu(
                    tooltip: 'Opciones de combo',
                    onSelected: (val) {
                      if (val == 'edit') onEdit();
                      if (val == 'delete') onDelete();
                    },
                    items: const [
                      AppMoreMenuItem(value: 'edit', label: 'Editar combo', icon: AppIcons.edit),
                      AppMoreMenuItem(value: 'delete', label: 'Eliminar combo', icon: AppIcons.delete, isDanger: true),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(combo.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.textTheme.titleSmall),
          Text(
            '${combo.items.length} productos',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Divider(height: 8, color: AppColor.divider(context)),
          const SizedBox(height: 2),
          Text(
            currencyFormatter.format(combo.salePrice),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.titleSmall?.copyWith(color: context.colorScheme.onSurface),
          ),
          Text(
            !isComplete
                ? 'Incompleto'
                : (isOrder ? 'Como pedido' : (isOutOfStock ? 'Sin stock' : '$available disponible${available == 1 ? '' : 's'}')),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.labelSmall?.copyWith(
              color: !isComplete
                  ? AppColor.closedDot(context)
                  : (isOrder
                      ? AppColor.orderDot(context)
                      : (isOutOfStock ? AppColor.closedDot(context) : context.colorScheme.onSurfaceVariant)),
              fontWeight: (!isComplete || isOrder || isOutOfStock) ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
          SizedBox(
            height: 16 * MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.8),
            child: savings > 0
                ? Text(
                    'Descuento ${currencyFormatter.format(savings)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.labelSmall?.copyWith(color: AppColor.activeDot(context), fontWeight: FontWeight.w600),
                  )
                : null,
          ),
          const Spacer(),
          const SizedBox(height: 4),
          if (appliedInCartCount == 0)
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
                    onTap: () => _handleAddTap(context, isComplete),
                    child: Center(
                      child: Text(
                        !isComplete ? 'No disponible' : (isOutOfStock ? 'Crear pedido' : 'Agregar'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.labelMedium?.copyWith(
                          color: (isJornadaFinalizada || !isComplete)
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
                _ComboStepButton(
                  key: const ValueKey('combo_minus'),
                  tooltip: 'Quitar combo',
                  icon: AppIcons.minus,
                  color: context.colorScheme.error,
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    onRemoveCombo();
                  },
                ),
                Text(
                  '$appliedInCartCount',
                  style: context.textTheme.titleSmall?.copyWith(
                    color: isOrder ? AppColor.orderDot(context) : AppColor.activeDot(context),
                  ),
                ),
                _ComboStepButton(
                  key: const ValueKey('combo_plus'),
                  tooltip: isOutOfStock ? 'Agregar como pedido' : 'Agregar combo',
                  icon: AppIcons.plus,
                  color: (isJornadaFinalizada || !isComplete)
                      ? context.colorScheme.onSurfaceVariant.withValues(alpha: 0.45)
                      : context.colorScheme.onSurface,
                  onPressed: () => _handleAddTap(context, isComplete),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _ComboStepButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  const _ComboStepButton({super.key, required this.tooltip, required this.icon, required this.color, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: PressScale(
        scale: 0.90,
        child: Material(
          color: AppColor.tonalBg(context),
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox(width: 36, height: 36, child: Center(child: AppIcon(icon, size: 18, color: color))),
          ),
        ),
      ),
    );
  }
}
