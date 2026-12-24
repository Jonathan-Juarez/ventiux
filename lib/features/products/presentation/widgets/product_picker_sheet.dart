import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/overlays/bottom_sheet_format.dart';
import '../../domain/entities/product.dart';

// Selector buscable reutilizable de productos con miniatura cuadrada
class ProductPickerSheet {
  static Future<Product?> show({
    required BuildContext context,
    required String title,
    required List<Product> products,
    required String Function(Product product) subtitleBuilder,
  }) {
    var query = '';
    return BottomSheetFormat.show<Product>(
      context: context,
      title: title,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setPickerState) {
          final filtered = query.trim().isEmpty
              ? products
              : products.where((p) => p.name.toLowerCase().contains(query.trim().toLowerCase())).toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                decoration: const InputDecoration(
                  hintText: 'Buscar producto',
                  prefixIcon: Padding(padding: EdgeInsets.all(12), child: AppIcon(AppIcons.search, size: 18)),
                ),
                onChanged: (v) => setPickerState(() => query = v),
              ),
              const SizedBox(height: AppSpacing.xs),
              for (var i = 0; i < filtered.length; i++) ...[
                if (i > 0) Divider(height: 1, color: AppColor.divider(context)),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: _ProductThumb(imagePath: filtered[i].imagePath),
                  title: Text(filtered[i].name, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(subtitleBuilder(filtered[i]), style: context.textTheme.bodySmall),
                  onTap: () => Navigator.pop(ctx, filtered[i]),
                ),
              ],
              if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Text('Sin resultados para "$query".', textAlign: TextAlign.center, style: context.textTheme.bodySmall),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ProductThumb extends StatelessWidget {
  final String? imagePath;
  const _ProductThumb({this.imagePath});

  @override
  Widget build(BuildContext context) {
    final hasImage = imagePath != null && imagePath!.isNotEmpty;
    return ClipRRect(
      borderRadius: AppSpacing.borderSmall,
      child: Container(
        width: 40,
        height: 40,
        color: AppColor.tonalBg(context),
        child: hasImage
            ? Image.file(
                File(imagePath!),
                cacheWidth: 160,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Center(child: AppIcon(AppIcons.food, size: 18, color: context.colorScheme.onSurfaceVariant)),
              )
            : Center(child: AppIcon(AppIcons.food, size: 18, color: context.colorScheme.onSurfaceVariant)),
      ),
    );
  }
}
