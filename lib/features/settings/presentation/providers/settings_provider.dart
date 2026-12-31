import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/app_settings.dart';

const _businessKey = 'settings_business_name';
const _businessLogoKey = 'settings_business_logo_path';
const _bankKey = 'settings_bank_name';
const _holderKey = 'settings_account_holder';
const _accountKey = 'settings_transfer_account';
const _minStockKey = 'settings_default_min_stock';
const _firstUsedKey = 'settings_first_used_at';
const _lastBackupKey = 'settings_last_backup_at';
const _cloudBackupFreqKey = 'settings_cloud_backup_freq_days';
const _lastCloudBackupKey = 'settings_last_cloud_backup_at';

// Persiste preferencias del vendedor en SharedPreferences
class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    _load();
    return const AppSettings();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = AppSettings(
      businessName: prefs.getString(_businessKey) ?? '',
      businessLogoPath: prefs.getString(_businessLogoKey) ?? '',
      bankName: prefs.getString(_bankKey) ?? '',
      accountHolder: prefs.getString(_holderKey) ?? '',
      transferAccount: prefs.getString(_accountKey) ?? '',
      defaultMinStock: prefs.getInt(_minStockKey) ?? 5,
      firstUsedAt: DateTime.tryParse(prefs.getString(_firstUsedKey) ?? ''),
      lastBackupAt: DateTime.tryParse(prefs.getString(_lastBackupKey) ?? ''),
      cloudBackupFrequencyDays: prefs.getInt(_cloudBackupFreqKey) ?? 1,
      lastCloudBackupAt: DateTime.tryParse(prefs.getString(_lastCloudBackupKey) ?? ''),
    );
  }

  Future<void> save(AppSettings updated) async {
    state = updated;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_businessKey, updated.businessName);
    await prefs.setString(_businessLogoKey, updated.businessLogoPath);
    await prefs.setString(_bankKey, updated.bankName);
    await prefs.setString(_holderKey, updated.accountHolder);
    await prefs.setString(_accountKey, updated.transferAccount);
    await prefs.setInt(_minStockKey, updated.defaultMinStock);
    if (updated.firstUsedAt != null) {
      await prefs.setString(_firstUsedKey, updated.firstUsedAt!.toIso8601String());
    }
    if (updated.lastBackupAt != null) {
      await prefs.setString(_lastBackupKey, updated.lastBackupAt!.toIso8601String());
    }
    await prefs.setInt(_cloudBackupFreqKey, updated.cloudBackupFrequencyDays);
    if (updated.lastCloudBackupAt != null) {
      await prefs.setString(_lastCloudBackupKey, updated.lastCloudBackupAt!.toIso8601String());
    }
  }

  Future<void> markCloudBackupDone(DateTime when) => save(state.copyWith(lastCloudBackupAt: when));

  Future<void> ensureFirstUsedRecorded() async {
    if (state.firstUsedAt != null) return;
    await save(state.copyWith(firstUsedAt: DateTime.now()));
  }

  Future<void> markBackupDone() => save(state.copyWith(lastBackupAt: DateTime.now()));
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);
