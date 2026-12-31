import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/app_settings.dart';

const _businessKey = 'settings_business_name';
const _businessLogoKey = 'settings_business_logo_path';
const _bankKey = 'settings_bank_name';
const _holderKey = 'settings_account_holder';
const _accountKey = 'settings_transfer_account';
const _transferNoteKey = 'settings_transfer_note';
const _cardFeeKey = 'settings_card_fee_percent';
const _minStockKey = 'settings_default_min_stock';
const _firstUsedKey = 'settings_first_used_at';
const _lastBackupKey = 'settings_last_backup_at';
const _cloudBackupFreqKey = 'settings_cloud_backup_freq_days';
const _lastCloudBackupKey = 'settings_last_cloud_backup_at';

// Persiste preferencias del vendedor aisladas por cuenta en SharedPreferences
class SettingsNotifier extends Notifier<AppSettings> {
  String _userPrefix = '';

  @override
  AppSettings build() {
    _load();
    return const AppSettings();
  }

  String _k(String base) => _userPrefix.isEmpty ? base : '${_userPrefix}_$base';

  Future<void> switchUser(String? userId) async {
    final safeId = (userId ?? '').replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
    _userPrefix = safeId;
    await _load();
  }

  Future<void> clearUserPrefs(String userId) async {
    final safeId = userId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
    if (safeId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    for (final base in [
      _businessKey,
      _businessLogoKey,
      _bankKey,
      _holderKey,
      _accountKey,
      _transferNoteKey,
      _cardFeeKey,
      _minStockKey,
      _firstUsedKey,
      _lastBackupKey,
      _cloudBackupFreqKey,
      _lastCloudBackupKey,
    ]) {
      await prefs.remove('${safeId}_$base');
    }
    if (_userPrefix == safeId) state = const AppSettings();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = AppSettings(
      businessName: prefs.getString(_k(_businessKey)) ?? '',
      businessLogoPath: prefs.getString(_k(_businessLogoKey)) ?? '',
      bankName: prefs.getString(_k(_bankKey)) ?? '',
      accountHolder: prefs.getString(_k(_holderKey)) ?? '',
      transferAccount: prefs.getString(_k(_accountKey)) ?? '',
      transferNote: prefs.getString(_k(_transferNoteKey)) ?? '',
      cardFeePercent: prefs.getDouble(_k(_cardFeeKey)) ?? 0.0,
      defaultMinStock: prefs.getInt(_k(_minStockKey)) ?? 5,
      firstUsedAt: DateTime.tryParse(prefs.getString(_k(_firstUsedKey)) ?? ''),
      lastBackupAt: DateTime.tryParse(prefs.getString(_k(_lastBackupKey)) ?? ''),
      cloudBackupFrequencyDays: prefs.getInt(_k(_cloudBackupFreqKey)) ?? 1,
      lastCloudBackupAt: DateTime.tryParse(prefs.getString(_k(_lastCloudBackupKey)) ?? ''),
    );
  }

  Future<void> save(AppSettings updated) async {
    state = updated;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_k(_businessKey), updated.businessName);
    await prefs.setString(_k(_businessLogoKey), updated.businessLogoPath);
    await prefs.setString(_k(_bankKey), updated.bankName);
    await prefs.setString(_k(_holderKey), updated.accountHolder);
    await prefs.setString(_k(_accountKey), updated.transferAccount);
    await prefs.setString(_k(_transferNoteKey), updated.transferNote);
    await prefs.setDouble(_k(_cardFeeKey), updated.cardFeePercent);
    await prefs.setInt(_k(_minStockKey), updated.defaultMinStock);
    if (updated.firstUsedAt != null) {
      await prefs.setString(_k(_firstUsedKey), updated.firstUsedAt!.toIso8601String());
    }
    if (updated.lastBackupAt != null) {
      await prefs.setString(_k(_lastBackupKey), updated.lastBackupAt!.toIso8601String());
    }
    await prefs.setInt(_k(_cloudBackupFreqKey), updated.cloudBackupFrequencyDays);
    if (updated.lastCloudBackupAt != null) {
      await prefs.setString(_k(_lastCloudBackupKey), updated.lastCloudBackupAt!.toIso8601String());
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
