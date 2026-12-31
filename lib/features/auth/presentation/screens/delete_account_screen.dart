import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/backup_service.dart';
import '../../../../core/result/result.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/controls/button_format.dart';
import '../../../../core/widgets/layout/container_format.dart';
import '../../../../core/widgets/layout/scaffold_format.dart';
import '../../../../core/widgets/overlays/dialog_format.dart';
import '../../../../core/widgets/overlays/snack_bar_format.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../providers/auth_subscription_provider.dart';

// Pantalla dedicada para advertir lo que se pierde antes de eliminar la cuenta
class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  static Future<void> show(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const DeleteAccountScreen()),
    );
  }

  @override
  ConsumerState<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  bool _isExporting = false;

  Future<void> _exportBeforeDelete() async {
    final settings = ref.read(settingsProvider);
    setState(() => _isExporting = true);
    final result = await BackupService.exportBackup(
      businessName: settings.businessName,
      businessLogoPath: settings.businessLogoPath,
    );
    if (!mounted) return;
    setState(() => _isExporting = false);
    switch (result) {
      case Success(data: final path) when path != null:
        SnackBarFormat().show(context, 'Respaldo ZIP guardado.');
      case Success():
        break;
      case Failure(:final message):
        SnackBarFormat().show(context, message, isError: true);
    }
  }

  Future<void> _confirmAndDelete() async {
    final confirmed = await DialogFormat.confirm(
      context: context,
      title: '¿Eliminar cuenta definitivamente?',
      message: 'Esta acción no se puede deshacer. Se borrarán tu cuenta, tus datos locales, tu respaldo en la nube y se cancelará tu acceso.',
      confirmLabel: 'Sí, eliminar cuenta',
      cancelLabel: 'Cancelar',
      isDanger: true,
    );
    if (confirmed != true || !mounted) return;

    final ok = await ref.read(authSubscriptionProvider.notifier).deleteAccountPermanently();
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      SnackBarFormat().show(context, 'Tu cuenta fue eliminada permanentemente.');
    } else {
      final err = ref.read(authSubscriptionProvider).errorMessage ?? 'No se pudo eliminar la cuenta.';
      SnackBarFormat().show(context, err, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authSubscriptionProvider);
    final bottomPadding = ScaffoldFormat.bottomPadding(context);

    return ScaffoldFormat(
      title: Text('Eliminar cuenta', style: context.textTheme.titleLarge),
      body: ListView(
        padding: EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, bottomPadding),
        children: [
          ContainerFormat(
            padding: const EdgeInsets.all(AppSpacing.md),
            borderColor: context.colorScheme.error.withValues(alpha: 0.45),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    AppIcon(AppIcons.alert, size: 22, color: context.colorScheme.error),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        'Esta acción es permanente',
                        style: context.textTheme.titleMedium?.copyWith(color: context.colorScheme.error),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Al eliminar tu cuenta (${auth.email ?? "actual"}) perderás de forma definitiva:',
                  style: context.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text('• Todos tus productos, fotos, combos, clientes, jornadas y ventas locales.', style: context.textTheme.bodySmall),
                const SizedBox(height: 4),
                Text('• Tu copia de respaldo privada en la nube.', style: context.textTheme.bodySmall),
                const SizedBox(height: 4),
                Text('• Tu prueba gratuita o membresía mensual activa.', style: context.textTheme.bodySmall),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Si deseas conservar tus registros antes de salir, exporta primero un respaldo local en formato ZIP.',
                  style: context.textTheme.bodySmall?.copyWith(color: context.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ButtonFormat(
            label: 'Exportar respaldo ZIP',
            variant: ButtonFormatVariant.secondary,
            isLoading: _isExporting,
            isExpanded: true,
            onPressed: _isExporting || auth.isBusy ? null : _exportBeforeDelete,
          ),
          const SizedBox(height: AppSpacing.sm),
          ButtonFormat(
            label: 'Eliminar cuenta permanentemente',
            variant: ButtonFormatVariant.danger,
            isLoading: auth.isBusy,
            isExpanded: true,
            onPressed: auth.isBusy ? null : _confirmAndDelete,
          ),
        ],
      ),
    );
  }
}
