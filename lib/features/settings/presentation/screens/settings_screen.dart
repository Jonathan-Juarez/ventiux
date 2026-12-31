import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/database/backup_service.dart';
import '../../../../core/services/cloud_backup_service.dart';
import '../../../../core/result/result.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme_controller.dart';
import '../../../../core/theme/theme_reveal_overlay.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/utils/image_storage_helper.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/controls/button_format.dart';
import '../../../../core/widgets/controls/press_scale.dart';
import '../../../../core/widgets/controls/text_field_format.dart';
import '../../../../core/widgets/controls/tonal_pill.dart';
import '../../../../core/widgets/layout/container_format.dart';
import '../../../../core/widgets/layout/scaffold_format.dart';
import '../../../../core/widgets/overlays/bottom_sheet_format.dart';
import '../../../../core/widgets/overlays/dialog_format.dart';
import '../../../../core/widgets/overlays/snack_bar_format.dart';
import '../../../auth/presentation/providers/auth_subscription_provider.dart';
import '../../../auth/presentation/screens/delete_account_screen.dart';
import '../../../customers/presentation/providers/customer_provider.dart';
import '../../../customers/presentation/widgets/customers_sheet.dart';
import '../../../products/presentation/providers/product_riverpod.dart';
import '../../../sales/presentation/providers/sale_riverpod.dart';
import '../../../sales/presentation/widgets/transfer_info_card.dart';
import '../../domain/entities/app_settings.dart';
import '../providers/settings_provider.dart';
import 'app_tour_screen.dart';

// Vista de ajustes con perfil del negocio arriba, auto-guardado y respaldos locales
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _businessController = TextEditingController();
  final _bankController = TextEditingController();
  final _holderController = TextEditingController();
  final _accountController = TextEditingController();
  final _transferNoteController = TextEditingController();
  final _cardFeeController = TextEditingController();
  final _minStockController = TextEditingController();
  Timer? _debounce;
  bool _initialized = false;
  String? _busyBackupAction;
  bool _showSavedHint = false;

  bool get _isBackingUp => _busyBackupAction != null;

  @override
  void dispose() {
    _debounce?.cancel();
    _businessController.dispose();
    _bankController.dispose();
    _holderController.dispose();
    _accountController.dispose();
    _transferNoteController.dispose();
    _cardFeeController.dispose();
    _minStockController.dispose();
    super.dispose();
  }

  void _syncControllers(AppSettings settings) {
    if (_initialized) return;
    _businessController.text = settings.businessName;
    _bankController.text = settings.bankName;
    _holderController.text = settings.accountHolder;
    _accountController.text = settings.transferAccount;
    _transferNoteController.text = settings.transferNote;
    _cardFeeController.text = settings.cardFeePercent > 0
        ? settings.cardFeePercent.toStringAsFixed(
            settings.cardFeePercent % 1 == 0 ? 0 : 2,
          )
        : '';
    _minStockController.text = '${settings.defaultMinStock}';
    _initialized = true;
  }

  void _scheduleAutoSave() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), _saveSettings);
  }

  void _flashSaved() {
    if (!mounted) return;
    setState(() => _showSavedHint = true);
    Timer(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _showSavedHint = false);
    });
  }

  Future<void> _saveSettings() async {
    final account = _accountController.text.trim();
    if (AppValidators.clabeOrCard(account) != null) return;
    final current = ref.read(settingsProvider);
    final minStock =
        int.tryParse(_minStockController.text.trim()) ??
        current.defaultMinStock;
    final rawFee =
        double.tryParse(_cardFeeController.text.trim().replaceAll(',', '.')) ??
        0.0;
    final cardFee = rawFee.clamp(0.0, 50.0);
    final next = current.copyWith(
      businessName: _businessController.text.trim(),
      bankName: _bankController.text.trim(),
      accountHolder: _holderController.text.trim(),
      transferAccount: account,
      transferNote: _transferNoteController.text.trim(),
      cardFeePercent: cardFee,
      defaultMinStock: minStock < 0 ? 0 : minStock,
    );
    if (next == current) return;
    await ref.read(settingsProvider.notifier).save(next);
    _flashSaved();
  }

  Future<void> _pickBusinessLogo(ImageSource source) async {
    try {
      final path = await ImageStorageHelper.pickCropAndSaveWebp(
        context: context,
        source: source,
        folderName: 'business_profile',
        filePrefix: 'logo',
        maxDimension: 512,
        quality: 82,
      );
      if (path == null || !mounted) return;
      final current = ref.read(settingsProvider);
      await ref
          .read(settingsProvider.notifier)
          .save(current.copyWith(businessLogoPath: path));
      _flashSaved();
    } catch (_) {
      if (!mounted) return;
      SnackBarFormat().show(
        context,
        'No se pudo cargar o recortar el logo.',
        isError: true,
      );
    }
  }

  Future<void> _removeBusinessLogo() async {
    final current = ref.read(settingsProvider);
    await ref
        .read(settingsProvider.notifier)
        .save(current.copyWith(businessLogoPath: ''));
    _flashSaved();
  }

  Future<void> _showLogoSheet(bool hasLogo) {
    return BottomSheetFormat.show(
      context: context,
      title: 'Logo del negocio',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Este logo aparecerá en los tickets de venta que compartas con tus clientes.',
            style: ctx.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          ButtonFormat(
            label: 'Elegir de galería',
            variant: ButtonFormatVariant.secondary,
            isExpanded: true,
            onPressed: () {
              Navigator.pop(ctx);
              _pickBusinessLogo(ImageSource.gallery);
            },
          ),
          const SizedBox(height: AppSpacing.xs),
          ButtonFormat(
            label: 'Tomar foto',
            variant: ButtonFormatVariant.secondary,
            isExpanded: true,
            onPressed: () {
              Navigator.pop(ctx);
              _pickBusinessLogo(ImageSource.camera);
            },
          ),
          if (hasLogo) ...[
            const SizedBox(height: AppSpacing.xs),
            ButtonFormat(
              label: 'Quitar logo',
              variant: ButtonFormatVariant.text,
              isExpanded: true,
              onPressed: () {
                Navigator.pop(ctx);
                _removeBusinessLogo();
              },
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _exportBackup() async {
    final settings = ref.read(settingsProvider);
    setState(() => _busyBackupAction = 'export');
    final result = await BackupService.exportBackup(
      businessName: settings.businessName,
      businessLogoPath: settings.businessLogoPath,
    );
    if (!mounted) return;
    setState(() => _busyBackupAction = null);
    switch (result) {
      case Success(data: final path) when path != null:
        await ref.read(settingsProvider.notifier).markBackupDone();
        if (mounted) SnackBarFormat().show(context, 'Respaldo guardado.');
      case Success():
        break;
      case Failure(:final message):
        SnackBarFormat().show(context, message, isError: true);
    }
  }

  Future<void> _importBackup() async {
    final isSubActive =
        ref.read(authSubscriptionProvider).subscription?.isActive == true;
    if (!isSubActive) {
      SnackBarFormat().show(
        context,
        'Importar respaldo se habilita con la membresía activa.',
        isError: true,
      );
      return;
    }
    final confirmed = await DialogFormat.confirm(
      context: context,
      title: 'Importar respaldo',
      message:
          'Se reemplazarán tus productos, fotos y ventas actuales con los datos del archivo ZIP.',
      confirmLabel: 'Importar respaldo',
      cancelLabel: 'Cancelar',
      isDanger: true,
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busyBackupAction = 'import');
    final result = await BackupService.importBackup();
    if (!mounted) return;
    setState(() => _busyBackupAction = null);
    switch (result) {
      case Success(data: final profile) when profile != null:
        final current = ref.read(settingsProvider);
        final updated = current.copyWith(
          businessName:
              (profile.businessName != null && profile.businessName!.isNotEmpty)
              ? profile.businessName
              : current.businessName,
          businessLogoPath:
              (profile.businessLogoPath != null &&
                  profile.businessLogoPath!.isNotEmpty)
              ? profile.businessLogoPath
              : current.businessLogoPath,
        );
        if (updated != current) {
          await ref.read(settingsProvider.notifier).save(updated);
          _businessController.text = updated.businessName;
        }
        await ref.read(productProvider.notifier).loadProducts();
        await ref.read(productProvider.notifier).loadCombos();
        await ref.read(customerProvider.notifier).loadCustomers();
        await ref.read(saleProvider.notifier).loadEvents();
        await ref.read(saleProvider.notifier).loadSalesHistory();
        if (!mounted) return;
        SnackBarFormat().show(context, 'Respaldo restaurado correctamente.');
      case Success():
        break;
      case Failure(:final message):
        SnackBarFormat().show(context, message, isError: true);
    }
  }

  Future<void> _uploadCloudBackup() async {
    final settings = ref.read(settingsProvider);
    setState(() => _busyBackupAction = 'cloud_upload');
    final result = await CloudBackupService.uploadBackup(
      businessName: settings.businessName,
      businessLogoPath: settings.businessLogoPath,
    );
    if (!mounted) return;
    setState(() => _busyBackupAction = null);
    switch (result) {
      case Success(:final data):
        await ref.read(settingsProvider.notifier).markCloudBackupDone(data);
        if (mounted)
          SnackBarFormat().show(context, 'Copia guardada en la nube.');
      case Failure(:final message):
        SnackBarFormat().show(context, message, isError: true);
    }
  }

  Future<void> _restoreCloudBackup() async {
    final confirmed = await DialogFormat.confirm(
      context: context,
      title: 'Restaurar desde la nube',
      message:
          'Se reemplazarán tus productos, fotos y ventas actuales con tu última copia en la nube.',
      confirmLabel: 'Restaurar copia',
      cancelLabel: 'Cancelar',
      isDanger: true,
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busyBackupAction = 'cloud_restore');
    final result = await CloudBackupService.restoreFromCloud();
    if (!mounted) return;
    setState(() => _busyBackupAction = null);
    switch (result) {
      case Success(data: final profile) when profile != null:
        final current = ref.read(settingsProvider);
        final updated = current.copyWith(
          businessName:
              (profile.businessName != null && profile.businessName!.isNotEmpty)
              ? profile.businessName
              : current.businessName,
          businessLogoPath:
              (profile.businessLogoPath != null &&
                  profile.businessLogoPath!.isNotEmpty)
              ? profile.businessLogoPath
              : current.businessLogoPath,
        );
        if (updated != current) {
          await ref.read(settingsProvider.notifier).save(updated);
          _businessController.text = updated.businessName;
        }
        await ref.read(productProvider.notifier).loadProducts();
        await ref.read(productProvider.notifier).loadCombos();
        await ref.read(customerProvider.notifier).loadCustomers();
        await ref.read(saleProvider.notifier).loadEvents();
        await ref.read(saleProvider.notifier).loadSalesHistory();
        await ref
            .read(settingsProvider.notifier)
            .markCloudBackupDone(DateTime.now());
        if (mounted)
          SnackBarFormat().show(context, 'Respaldo restaurado desde la nube.');
      case Success():
        break;
      case Failure(:final message):
        SnackBarFormat().show(context, message, isError: true);
    }
  }

  Future<void> _changeTheme(BuildContext tapContext, ThemeMode mode) async {
    final current = ref.read(themeModeProvider);
    if (current == mode) return;
    final currentBrightness = Theme.of(context).brightness;
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final targetBrightness = switch (mode) {
      ThemeMode.light => Brightness.light,
      ThemeMode.dark => Brightness.dark,
      ThemeMode.system => platformBrightness,
    };
    if (currentBrightness == targetBrightness) {
      await ref.read(themeModeProvider.notifier).setMode(mode);
      return;
    }
    final box = tapContext.findRenderObject() as RenderBox?;
    final origin = box != null
        ? box.localToGlobal(box.size.center(Offset.zero))
        : Offset.zero;
    final overlay = ThemeRevealOverlay.of(context);
    if (overlay != null) {
      await overlay.animateChange(
        origin: origin,
        applyTheme: () => ref.read(themeModeProvider.notifier).setMode(mode),
      );
    } else {
      await ref.read(themeModeProvider.notifier).setMode(mode);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final glassBlurEnabled = ref.watch(glassBlurProvider);
    final settings = ref.watch(settingsProvider);
    _syncControllers(settings);

    ref.listen<AppSettings>(settingsProvider, (prev, next) {
      if (prev == const AppSettings() && next != prev) {
        _businessController.text = next.businessName;
        _bankController.text = next.bankName;
        _holderController.text = next.accountHolder;
        _accountController.text = next.transferAccount;
      }
    });

    final bottomClearance = ScaffoldFormat.bottomPadding(context);
    final hasLogo = settings.businessLogoPath.isNotEmpty;

    return ScaffoldFormat(
      title: Row(
        children: [
          Text('Ajustes', style: context.textTheme.titleLarge),
          if (_showSavedHint) ...[
            const SizedBox(width: AppSpacing.sm),
            Text(
              'Guardado',
              style: context.textTheme.labelSmall?.copyWith(
                color: context.colorScheme.primary,
              ),
            ),
          ],
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
          bottomClearance,
        ),
        children: [
          ContainerFormat(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: GestureDetector(
                    onTap: () => _showLogoSheet(hasLogo),
                    child: SizedBox(
                      width: 104,
                      height: 104,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: ClipRRect(
                              borderRadius: AppSpacing.borderLarge,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppColor.tonalBg(context),
                                  borderRadius: AppSpacing.borderLarge,
                                  border: Border.all(
                                    color: AppColor.tonalBorder(context),
                                  ),
                                ),
                                padding: hasLogo
                                    ? EdgeInsets.zero
                                    : const EdgeInsets.all(20),
                                child: hasLogo
                                    ? Image.file(
                                        File(settings.businessLogoPath),
                                        cacheWidth: 300,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => Image.asset(
                                          context.isDark
                                              ? 'assets/ventiux_dark.png'
                                              : 'assets/ventiux_light.png',
                                          fit: BoxFit.contain,
                                        ),
                                      )
                                    : Image.asset(
                                        context.isDark
                                            ? 'assets/ventiux_dark.png'
                                            : 'assets/ventiux_light.png',
                                        fit: BoxFit.contain,
                                      ),
                              ),
                            ),
                          ),
                          Positioned(
                            right: -4,
                            bottom: -4,
                            child: PressScale(
                              scale: 0.90,
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: context.colorScheme.onSurface,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: context.colorScheme.surface,
                                    width: 2,
                                  ),
                                ),
                                child: Center(
                                  child: AppIcon(
                                    AppIcons.edit,
                                    size: 15,
                                    color: context.colorScheme.surface,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Nombre del negocio',
                  style: context.textTheme.labelMedium,
                ),
                const SizedBox(height: AppSpacing.xxs),
                TextFieldFormat(
                  controller: _businessController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(hintText: 'Ej: Mi negocio'),
                  onChanged: (_) => _scheduleAutoSave(),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ContainerFormat(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    AppIcon(
                      AppIcons.transfer,
                      size: 18,
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      'Datos para transferencia',
                      style: context.textTheme.titleSmall,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Se guardan automáticamente al escribir y aparecen al cobrar por transferencia.',
                  style: context.textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                BankTransferCard(
                  bankName: _bankController.text,
                  accountHolder: _holderController.text,
                  accountNumber: _accountController.text,
                  note: _transferNoteController.text,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text('Banco', style: context.textTheme.labelMedium),
                const SizedBox(height: AppSpacing.xxs),
                TextFieldFormat(
                  controller: _bankController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    hintText: 'Ej: BBVA, Nu, Banamex',
                  ),
                  onChanged: (_) {
                    setState(() {});
                    _scheduleAutoSave();
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                Text('Titular', style: context.textTheme.labelMedium),
                const SizedBox(height: AppSpacing.xxs),
                TextFieldFormat(
                  controller: _holderController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    hintText: 'Nombre de quien recibe',
                  ),
                  onChanged: (_) {
                    setState(() {});
                    _scheduleAutoSave();
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'CLABE o número de tarjeta',
                  style: context.textTheme.labelMedium,
                ),
                const SizedBox(height: AppSpacing.xxs),
                TextFieldFormat(
                  controller: _accountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(18),
                  ],
                  validator: AppValidators.clabeOrCard,
                  decoration: const InputDecoration(
                    hintText: '16 o 18 dígitos',
                  ),
                  onChanged: (_) {
                    setState(() {});
                    _scheduleAutoSave();
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Concepto (opcional)',
                  style: context.textTheme.labelMedium,
                ),
                const SizedBox(height: AppSpacing.xxs),
                TextFieldFormat(
                  controller: _transferNoteController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'Ej: Tu nombre',
                  ),
                  onChanged: (_) {
                    setState(() {});
                    _scheduleAutoSave();
                  },
                ),
                Divider(
                  height: AppSpacing.lg,
                  color: AppColor.divider(context),
                ),
                Row(
                  children: [
                    AppIcon(
                      AppIcons.card,
                      size: 18,
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      'Comisión de terminal',
                      style: context.textTheme.titleSmall,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Si cobras con terminal, indica el % que descuenta para ver cuánto recibes al cobrar.',
                  style: context.textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFieldFormat(
                  controller: _cardFeeController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Ej: 3.6',
                    suffixText: '%',
                  ),
                  onChanged: (_) => _scheduleAutoSave(),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Builder(
            builder: (context) {
              final customerCount = ref.watch(customerProvider).length;
              return ContainerFormat(
                padding: const EdgeInsets.all(AppSpacing.md),
                onTap: () => CustomersSheet.showManage(context),
                child: Row(
                  children: [
                    AppIcon(
                      AppIcons.user,
                      size: 20,
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Clientes frecuentes',
                            style: context.textTheme.titleSmall,
                          ),
                          Text(
                            customerCount == 0
                                ? 'Guarda clientes habituales y consulta su historial'
                                : '$customerCount ${customerCount == 1 ? "cliente guardado" : "clientes guardados"} · Ver historial',
                            style: context.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 22,
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          ContainerFormat(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Alerta de inventario',
                  style: context.textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Se muestra al crear una jornada cuando un producto alcanza esta cantidad o menos.',
                  style: context.textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text('Stock mínimo', style: context.textTheme.labelMedium),
                const SizedBox(height: AppSpacing.xxs),
                TextFieldFormat(
                  controller: _minStockController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (val) => AppValidators.nonNegativeInt(
                    val,
                    required: true,
                    message: 'Mínimo 0',
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Ej: 5',
                    suffixText: 'unidades',
                  ),
                  onChanged: (_) => _scheduleAutoSave(),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ContainerFormat(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Respaldo local', style: context.textTheme.titleSmall),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Guarda o restaura tus productos, fotos, ventas y perfil del negocio en un archivo ZIP.',
                  style: context.textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Builder(
                  builder: (context) {
                    final days = settings.daysSinceLastBackup;
                    final overdue = settings.needsBackupReminder;
                    final statusText = days == null
                        ? 'Aún no has exportado un respaldo local.'
                        : days == 0
                        ? 'Último respaldo: hoy.'
                        : 'Último respaldo hace $days ${days == 1 ? "día" : "días"}${overdue ? " — conviene exportar uno nuevo" : ""}.';
                    return Text(
                      statusText,
                      style: context.textTheme.labelSmall?.copyWith(
                        color: overdue
                            ? context.colorScheme.error
                            : context.colorScheme.onSurfaceVariant,
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: ButtonFormat(
                        label: 'Exportar respaldo',
                        isLoading: _busyBackupAction == 'export',
                        onPressed: _isBackingUp ? null : _exportBackup,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: ButtonFormat(
                        label: 'Importar respaldo',
                        variant: ButtonFormatVariant.secondary,
                        isLoading: _busyBackupAction == 'import',
                        onPressed: _isBackingUp ? null : _importBackup,
                      ),
                    ),
                  ],
                ),
                Divider(
                  height: AppSpacing.lg,
                  color: AppColor.divider(context),
                ),
                Text(
                  'Respaldo automático en la nube',
                  style: context.textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  settings.lastCloudBackupAt == null
                      ? 'Guarda una copia privada ligada a tu cuenta de Google.'
                      : 'Última copia en la nube: ${settings.lastCloudBackupAt!.day}/${settings.lastCloudBackupAt!.month}/${settings.lastCloudBackupAt!.year}',
                  style: context.textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  children: [
                    for (final (days, label) in [
                      (0, 'Apagado'),
                      (1, 'Diario'),
                      (3, 'Cada 3 días'),
                      (7, 'Semanal'),
                    ])
                      AppChoiceChip(
                        label: Text(label),
                        selected: settings.cloudBackupFrequencyDays == days,
                        showCheckmark: false,
                        selectedColor: context.colorScheme.onSurface,
                        labelStyle: TextStyle(
                          color: settings.cloudBackupFrequencyDays == days
                              ? context.colorScheme.surface
                              : context.colorScheme.onSurface,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                        backgroundColor: AppColor.tonalBg(context),
                        side: BorderSide(color: AppColor.tonalBorder(context)),
                        onSelected: (v) {
                          if (v) {
                            ref
                                .read(settingsProvider.notifier)
                                .save(
                                  settings.copyWith(
                                    cloudBackupFrequencyDays: days,
                                  ),
                                );
                          }
                        },
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: ButtonFormat(
                        label: 'Respaldar ahora',
                        variant: ButtonFormatVariant.secondary,
                        isLoading: _busyBackupAction == 'cloud_upload',
                        onPressed: _isBackingUp ? null : _uploadCloudBackup,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: ButtonFormat(
                        label: 'Restaurar nube',
                        variant: ButtonFormatVariant.secondary,
                        isLoading: _busyBackupAction == 'cloud_restore',
                        onPressed: _isBackingUp ? null : _restoreCloudBackup,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ContainerFormat(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Apariencia', style: context.textTheme.titleSmall),
                const SizedBox(height: AppSpacing.xs),
                _AnimatedThemeControl(
                  mode: themeMode,
                  onSelected: _changeTheme,
                ),
                const SizedBox(height: AppSpacing.xs),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Efecto vidrio',
                    style: context.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Desenfoque en barras y paneles. Desactivado ofrece mayor fluidez.',
                    style: context.textTheme.bodySmall,
                  ),
                  value: glassBlurEnabled,
                  onChanged: (v) =>
                      ref.read(glassBlurProvider.notifier).setEnabled(v),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ContainerFormat(
            padding: const EdgeInsets.all(AppSpacing.md),
            onTap: () => AppTourScreen.show(context),
            child: Row(
              children: [
                AppIcon(
                  AppIcons.info,
                  size: 20,
                  color: context.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Guía inicial', style: context.textTheme.titleSmall),
                      Text(
                        'Repasa los pasos esenciales para usar Ventiux',
                        style: context.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: context.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Builder(
            builder: (context) {
              final auth = ref.watch(authSubscriptionProvider);
              final sub = auth.subscription;
              final statusLabel = sub == null
                  ? 'Sin verificar'
                  : sub.isActive
                  ? 'Membresía activa · ${sub.daysRemaining} días'
                  : sub.isTrialing
                  ? 'Prueba gratis · ${sub.daysRemaining} días restantes'
                  : 'Membresía inactiva';
              return ContainerFormat(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Cuenta y membresía',
                      style: context.textTheme.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    if (auth.email != null)
                      Text(auth.email!, style: context.textTheme.bodySmall),
                    Text(
                      statusLabel,
                      style: context.textTheme.labelMedium?.copyWith(
                        color: sub?.isActive == true
                            ? context.colorScheme.primary
                            : context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (sub?.isActive != true) ...[
                      ButtonFormat(
                        label: 'Activar membresía (\$60/mes)',
                        isExpanded: true,
                        onPressed: () async {
                          final ok = await ref
                              .read(authSubscriptionProvider.notifier)
                              .openStripeCheckout();
                          if (!ok && context.mounted) {
                            SnackBarFormat().show(
                              context,
                              'No se pudo abrir el enlace de pago.',
                              isError: true,
                            );
                          }
                        },
                      ),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                    ButtonFormat(
                      label: 'Cerrar sesión',
                      variant: ButtonFormatVariant.secondary,
                      isExpanded: true,
                      onPressed: auth.isBusy
                          ? null
                          : () => ref
                                .read(authSubscriptionProvider.notifier)
                                .signOut(),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          ButtonFormat(
            label: 'Eliminar cuenta',
            variant: ButtonFormatVariant.text,
            isExpanded: true,
            onPressed: ref.watch(authSubscriptionProvider).isBusy
                ? null
                : () => DeleteAccountScreen.show(context),
          ),
        ],
      ),
    );
  }
}

class _AnimatedThemeControl extends StatelessWidget {
  final ThemeMode mode;
  final void Function(BuildContext tapContext, ThemeMode mode) onSelected;

  const _AnimatedThemeControl({required this.mode, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final options = [
      (ThemeMode.system, AppIcons.system, 'Sistema'),
      (ThemeMode.light, AppIcons.sun, 'Claro'),
      (ThemeMode.dark, AppIcons.moon, 'Oscuro'),
    ];

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColor.tonalBg(context),
        borderRadius: AppSpacing.borderPill,
        border: Border.all(color: AppColor.tonalBorder(context)),
      ),
      child: Row(
        children: [
          for (final (value, icon, label) in options)
            Expanded(
              child: Builder(
                builder: (tapCtx) => InkWell(
                  borderRadius: AppSpacing.borderPill,
                  onTap: () => onSelected(tapCtx, value),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: mode == value
                          ? context.colorScheme.onSurface
                          : Colors.transparent,
                      borderRadius: AppSpacing.borderPill,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AppIcon(
                          icon,
                          size: 16,
                          color: mode == value
                              ? context.colorScheme.surface
                              : context.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: mode == value
                                  ? context.colorScheme.surface
                                  : context.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
