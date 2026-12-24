import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/layout/container_format.dart';
import '../../../../core/widgets/overlays/snack_bar_format.dart';
import '../../../settings/presentation/providers/settings_provider.dart';

// Muestra los datos bancarios configurados al cobrar por transferencia con copia rápida
class TransferInfoCard extends ConsumerWidget {
  const TransferInfoCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    if (!settings.hasTransferInfo) {
      return ContainerFormat(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          children: [
            AppIcon(
              AppIcons.info,
              size: 16,
              color: context.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                'Agrega tu CLABE o tarjeta en Ajustes para mostrarla aquí al cobrar.',
                style: context.textTheme.bodySmall,
              ),
            ),
          ],
        ),
      );
    }

    return ContainerFormat(
      padding: const EdgeInsets.all(AppSpacing.sm),
      borderColor: AppColor.navActiveBorder(context),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIcon(
            AppIcons.transfer,
            size: 18,
            color: context.colorScheme.primary,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (settings.bankName.trim().isNotEmpty)
                  Text(
                    settings.bankName.trim(),
                    style: context.textTheme.labelLarge,
                  ),
                if (settings.accountHolder.trim().isNotEmpty)
                  Text(
                    settings.accountHolder.trim(),
                    style: context.textTheme.bodySmall,
                  ),
                if (settings.transferAccount.trim().isNotEmpty)
                  Text(
                    settings.transferAccount.trim(),
                    style: context.textTheme.titleSmall?.copyWith(
                      color: context.colorScheme.primary,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Copiar datos',
            visualDensity: VisualDensity.compact,
            icon: AppIcon(
              AppIcons.copy,
              size: 18,
              color: context.colorScheme.primary,
            ),
            onPressed: () async {
              await Clipboard.setData(
                ClipboardData(text: settings.copyableTransferText),
              );
              if (!context.mounted) return;
              SnackBarFormat().show(
                context,
                'Datos de transferencia copiados.',
              );
            },
          ),
        ],
      ),
    );
  }
}
