import 'package:equatable/equatable.dart';

// Configuración local del vendedor para cobros, reportes y valores por defecto
class AppSettings extends Equatable {
  static const int backupReminderDays = 14;
  static const int overdueApartadoDays = 3;

  final String businessName;
  final String businessLogoPath;
  final String bankName;
  final String accountHolder;
  final String transferAccount;
  final String transferNote;
  final double cardFeePercent;
  final int defaultMinStock;
  final DateTime? firstUsedAt;
  final DateTime? lastBackupAt;
  final int cloudBackupFrequencyDays;
  final DateTime? lastCloudBackupAt;

  const AppSettings({
    this.businessName = '',
    this.businessLogoPath = '',
    this.bankName = '',
    this.accountHolder = '',
    this.transferAccount = '',
    this.transferNote = '',
    this.cardFeePercent = 0.0,
    this.defaultMinStock = 5,
    this.firstUsedAt,
    this.lastBackupAt,
    this.cloudBackupFrequencyDays = 1,
    this.lastCloudBackupAt,
  });

  DateTime? get backupReferenceDate => lastBackupAt ?? firstUsedAt;

  int? get daysSinceLastBackup =>
      lastBackupAt == null ? null : DateTime.now().difference(lastBackupAt!).inDays;

  bool needsBackupReminderAt(DateTime now) {
    final ref = backupReferenceDate;
    if (ref == null) return false;
    return now.difference(ref).inDays >= backupReminderDays;
  }

  bool get needsBackupReminder => needsBackupReminderAt(DateTime.now());

  bool get needsCloudBackup {
    if (cloudBackupFrequencyDays <= 0) return false;
    final last = lastCloudBackupAt;
    if (last == null) return true;
    return DateTime.now().difference(last).inDays >= cloudBackupFrequencyDays;
  }

  bool get hasTransferInfo =>
      transferAccount.trim().isNotEmpty ||
      bankName.trim().isNotEmpty ||
      accountHolder.trim().isNotEmpty ||
      transferNote.trim().isNotEmpty;

  String get copyableTransferText {
    final account = transferAccount.trim();
    final digits = account.replaceAll(RegExp(r'\D'), '');
    final accountLabel = digits.length == 18
        ? 'CLABE'
        : (digits.length == 16 ? 'Tarjeta' : 'Cuenta');
    final lines = <String>[
      if (bankName.trim().isNotEmpty) 'Banco: ${bankName.trim()}',
      if (accountHolder.trim().isNotEmpty) 'Titular: ${accountHolder.trim()}',
      if (account.isNotEmpty) '$accountLabel: $account',
      if (transferNote.trim().isNotEmpty) 'Concepto: ${transferNote.trim()}',
    ];
    return lines.join('\n');
  }

  AppSettings copyWith({
    String? businessName,
    String? businessLogoPath,
    String? bankName,
    String? accountHolder,
    String? transferAccount,
    String? transferNote,
    double? cardFeePercent,
    int? defaultMinStock,
    DateTime? firstUsedAt,
    DateTime? lastBackupAt,
    int? cloudBackupFrequencyDays,
    DateTime? lastCloudBackupAt,
  }) {
    return AppSettings(
      businessName: businessName ?? this.businessName,
      businessLogoPath: businessLogoPath ?? this.businessLogoPath,
      bankName: bankName ?? this.bankName,
      accountHolder: accountHolder ?? this.accountHolder,
      transferAccount: transferAccount ?? this.transferAccount,
      transferNote: transferNote ?? this.transferNote,
      cardFeePercent: cardFeePercent ?? this.cardFeePercent,
      defaultMinStock: defaultMinStock ?? this.defaultMinStock,
      firstUsedAt: firstUsedAt ?? this.firstUsedAt,
      lastBackupAt: lastBackupAt ?? this.lastBackupAt,
      cloudBackupFrequencyDays: cloudBackupFrequencyDays ?? this.cloudBackupFrequencyDays,
      lastCloudBackupAt: lastCloudBackupAt ?? this.lastCloudBackupAt,
    );
  }

  @override
  List<Object?> get props => [
        businessName,
        businessLogoPath,
        bankName,
        accountHolder,
        transferAccount,
        transferNote,
        cardFeePercent,
        defaultMinStock,
        firstUsedAt,
        lastBackupAt,
        cloudBackupFrequencyDays,
        lastCloudBackupAt,
      ];
}
