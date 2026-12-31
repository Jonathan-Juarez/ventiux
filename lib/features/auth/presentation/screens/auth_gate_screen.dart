import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/backup_service.dart';
import '../../../../core/database/database_helper.dart';
import '../../../../core/services/cloud_backup_service.dart';
import '../../../../core/result/result.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/controls/button_format.dart';
import '../../../../core/widgets/layout/container_format.dart';
import '../../../../core/widgets/layout/scaffold_format.dart';
import '../../../../core/widgets/navigation/main_navigation_screen.dart';
import '../../../../core/widgets/overlays/snack_bar_format.dart';
import '../../../customers/presentation/providers/customer_provider.dart';
import '../../../notifications/presentation/providers/notifications_provider.dart';
import '../../../products/presentation/providers/product_riverpod.dart';
import '../../../sales/presentation/providers/sale_riverpod.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../providers/auth_subscription_provider.dart';

// Controla acceso según sesión con Google y estado real de prueba o membresía
class AuthGate extends ConsumerStatefulWidget {
  const AuthGate({super.key});

  @override
  ConsumerState<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends ConsumerState<AuthGate> with WidgetsBindingObserver {
  bool _checkedAutoBackup = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && ref.read(authSubscriptionProvider).isSignedIn) {
      ref.read(authSubscriptionProvider.notifier).refreshSubscription();
    }
  }

  void _maybeRunAutoBackup() {
    if (_checkedAutoBackup || !CloudBackupService.isConfigured) return;
    _checkedAutoBackup = true;
    Future.microtask(() async {
      final settings = ref.read(settingsProvider);
      if (settings.lastCloudBackupAt == null) {
        // En instalación nueva y vacía restaura automáticamente sin riesgo de sobrescribir datos locales
        final db = await DatabaseHelper.instance.database;
        final productRows = await db.rawQuery('SELECT COUNT(*) AS c FROM products');
        final productCount = (productRows.first['c'] as num?)?.toInt() ?? 0;
        if (productCount > 0) return;

        final restored = await CloudBackupService.restoreFromCloud();
        if (restored case Success(data: final profile) when profile != null) {
          final current = ref.read(settingsProvider);
          final updated = current.copyWith(
            businessName: (profile.businessName != null && profile.businessName!.isNotEmpty)
                ? profile.businessName
                : current.businessName,
            businessLogoPath: (profile.businessLogoPath != null && profile.businessLogoPath!.isNotEmpty)
                ? profile.businessLogoPath
                : current.businessLogoPath,
            lastCloudBackupAt: DateTime.now(),
          );
          await ref.read(settingsProvider.notifier).save(updated);
          await ref.read(productProvider.notifier).loadProducts();
          await ref.read(productProvider.notifier).loadCombos();
          await ref.read(customerProvider.notifier).loadCustomers();
          await ref.read(saleProvider.notifier).loadEvents();
          await ref.read(saleProvider.notifier).loadSalesHistory();
          await syncAppNotifications(ref);
          if (mounted) {
            SnackBarFormat().show(context, 'Tus datos se restauraron desde la nube.');
          }
        }
        return;
      }

      if (!settings.needsCloudBackup) return;
      final res = await CloudBackupService.uploadBackup(
        businessName: settings.businessName,
        businessLogoPath: settings.businessLogoPath,
      );
      if (res case Success(:final data)) {
        await ref.read(settingsProvider.notifier).markCloudBackupDone(data);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authSubscriptionProvider);

    if (auth.isInitializing || (auth.isSignedIn && auth.subscription == null && auth.isBusy)) {
      return const ScaffoldFormat(
        showBackButton: false,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (!auth.isSignedIn) {
      _checkedAutoBackup = false;
      return const _SignInScreen();
    }
    if (!auth.hasAccess) return const _SubscriptionExpiredScreen();
    _maybeRunAutoBackup();
    return const MainNavigationScreen();
  }
}

class _SignInScreen extends ConsumerWidget {
  const _SignInScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authSubscriptionProvider);

    return ScaffoldFormat(
      showBackButton: false,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: ContainerFormat(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Image.asset(
                    context.isDark ? 'assets/ventiux_dark.png' : 'assets/ventiux_light.png',
                    height: 64,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Inicia sesión en Ventiux',
                  style: context.textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Disfruta 7 días de prueba gratis con tu cuenta de Google. Tus ventas se guardan en tu teléfono sin depender de internet.',
                  style: context.textTheme.bodyMedium?.copyWith(color: context.colorScheme.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
                if (auth.errorMessage != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    auth.errorMessage!,
                    style: context.textTheme.bodySmall?.copyWith(color: context.colorScheme.error),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                ButtonFormat(
                  label: 'Continuar con Google',
                  isLoading: auth.isBusy,
                  isExpanded: true,
                  onPressed: () => ref.read(authSubscriptionProvider.notifier).signInWithGoogle(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SubscriptionExpiredScreen extends ConsumerStatefulWidget {
  const _SubscriptionExpiredScreen();

  @override
  ConsumerState<_SubscriptionExpiredScreen> createState() => _SubscriptionExpiredScreenState();
}

class _SubscriptionExpiredScreenState extends ConsumerState<_SubscriptionExpiredScreen> {
  bool _isExporting = false;

  Future<void> _exportBackup() async {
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

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authSubscriptionProvider);
    final sub = auth.subscription;
    final needsVerify = sub != null && (sub.isClockRolledBack || sub.isOfflineGraceExpired);
    final title = needsVerify ? 'Verifica tu membresía' : 'Tu acceso ha finalizado';
    final subtitle = sub?.isClockRolledBack == true
        ? 'Detectamos un cambio en la fecha del dispositivo. Conéctate a internet para validar tu acceso.'
        : needsVerify
            ? 'Pasaron varios días sin conexión. Conéctate a internet para validar tu membresía.'
            : 'Activa tu membresía mensual de \$60 MXN para continuar registrando ventas y productos. Siempre puedes exportar tus datos.';

    return ScaffoldFormat(
      showBackButton: false,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: ContainerFormat(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title, style: context.textTheme.headlineSmall, textAlign: TextAlign.center),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle,
                  style: context.textTheme.bodyMedium?.copyWith(color: context.colorScheme.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
                if (auth.email != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(auth.email!, style: context.textTheme.labelSmall, textAlign: TextAlign.center),
                ],
                if (auth.errorMessage != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    auth.errorMessage!,
                    style: context.textTheme.bodySmall?.copyWith(color: context.colorScheme.error),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                if (!needsVerify) ...[
                  ButtonFormat(
                    label: 'Activar membresía (\$60/mes)',
                    isExpanded: true,
                    onPressed: () async {
                      final opened = await ref.read(authSubscriptionProvider.notifier).openStripeCheckout();
                      if (!opened && context.mounted) {
                        SnackBarFormat().show(context, 'No se pudo abrir el enlace de pago.', isError: true);
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                ButtonFormat(
                  label: needsVerify ? 'Verificar conexión' : 'Ya pagué, verificar',
                  variant: needsVerify ? ButtonFormatVariant.primary : ButtonFormatVariant.secondary,
                  isLoading: auth.isBusy,
                  isExpanded: true,
                  onPressed: () => ref.read(authSubscriptionProvider.notifier).refreshSubscription(),
                ),
                const SizedBox(height: AppSpacing.xs),
                ButtonFormat(
                  label: 'Exportar respaldo ZIP',
                  variant: ButtonFormatVariant.secondary,
                  isLoading: _isExporting,
                  isExpanded: true,
                  onPressed: _exportBackup,
                ),
                const SizedBox(height: AppSpacing.xs),
                ButtonFormat(
                  label: 'Cerrar sesión',
                  variant: ButtonFormatVariant.text,
                  isExpanded: true,
                  onPressed: auth.isBusy ? null : () => ref.read(authSubscriptionProvider.notifier).signOut(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
