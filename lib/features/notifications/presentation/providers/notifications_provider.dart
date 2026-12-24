import 'dart:convert';
import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/result/result.dart';
import '../../../../core/services/notification_service.dart';
import '../../../products/presentation/providers/product_riverpod.dart';
import '../../../sales/domain/entities/sale.dart';
import '../../../sales/domain/entities/sales_insights.dart';
import '../../../sales/presentation/providers/sale_di.dart';
import '../../../settings/domain/entities/app_settings.dart';
import '../../../settings/presentation/providers/settings_provider.dart';

const _notificationsKey = 'local_notifications_items';
const _dismissedKeysKey = 'local_notifications_dismissed';

// Notificación local persistente con estado de lectura y clave única para evitar duplicados
class AppNotification extends Equatable {
  final String key;
  final String title;
  final String message;
  final String type;
  final DateTime createdAt;
  final bool isRead;

  const AppNotification({
    required this.key,
    required this.title,
    required this.message,
    required this.type,
    required this.createdAt,
    this.isRead = false,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) => AppNotification(
        key: json['key'] as String,
        title: json['title'] as String,
        message: json['message'] as String,
        type: (json['type'] as String?) ?? 'overdue',
        createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ?? DateTime.now(),
        isRead: (json['isRead'] as bool?) ?? false,
      );

  Map<String, dynamic> toJson() => {
        'key': key,
        'title': title,
        'message': message,
        'type': type,
        'createdAt': createdAt.toIso8601String(),
        'isRead': isRead,
      };

  AppNotification copyWith({String? title, String? message, bool? isRead}) => AppNotification(
        key: key,
        title: title ?? this.title,
        message: message ?? this.message,
        type: type,
        createdAt: createdAt,
        isRead: isRead ?? this.isRead,
      );

  @override
  List<Object?> get props => [key, title, message, type, createdAt, isRead];
}

// Estado local de notificaciones persistido en SharedPreferences sin migraciones de BD
class NotificationsNotifier extends Notifier<List<AppNotification>> {
  Set<String> _dismissed = {};
  bool _loaded = false;

  @override
  List<AppNotification> build() {
    _load();
    return const [];
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_notificationsKey);
    _dismissed = (prefs.getStringList(_dismissedKeysKey) ?? const []).toSet();
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = (jsonDecode(raw) as List<dynamic>)
            .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
            .where((n) => n.type != 'stock')
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        state = decoded;
      } catch (_) {}
    }
    _loaded = true;
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_notificationsKey, jsonEncode(state.map((e) => e.toJson()).toList()));
    await prefs.setStringList(_dismissedKeysKey, _dismissed.toList());
  }

  Future<void> syncGenerated(List<AppNotification> candidates) async {
    if (!_loaded) await _load();
    final byKey = {for (final n in state) n.key: n};
    var changed = false;

    for (final c in candidates) {
      if (_dismissed.contains(c.key)) continue;
      final existing = byKey[c.key];
      if (existing == null) {
        byKey[c.key] = c;
        changed = true;
      } else if (existing.title != c.title || existing.message != c.message) {
        byKey[c.key] = existing.copyWith(title: c.title, message: c.message);
        changed = true;
      }
    }

    if (!changed) return;
    final next = byKey.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    state = next;
    await _persist();
  }

  Future<void> markAsRead(String key) async {
    final next = [for (final n in state) n.key == key ? n.copyWith(isRead: true) : n];
    state = next;
    await _persist();
  }

  Future<void> markAllAsRead() async {
    final next = [for (final n in state) n.copyWith(isRead: true)];
    state = next;
    await _persist();
  }

  Future<void> remove(String key) async {
    _dismissed.add(key);
    state = state.where((n) => n.key != key).toList();
    await _persist();
  }
}

final notificationsProvider = NotifierProvider<NotificationsNotifier, List<AppNotification>>(NotificationsNotifier.new);

// Sincroniza en silencio los 3 recordatorios programados y actualiza el historial de avisos vencidos
Future<void> syncAppNotifications(WidgetRef ref) async {
  final products = ref.read(productProvider).products;
  final salesResult = await ref.read(getSalesUseCaseProvider)(eventId: null);
  final allSales = switch (salesResult) {
    Success(:final data) => data,
    Failure() => const <Sale>[],
  };

  final hasRealData = products.isNotEmpty || allSales.isNotEmpty;
  if (hasRealData) {
    await ref.read(settingsProvider.notifier).ensureFirstUsedRecorded();
  }

  final settings = ref.read(settingsProvider);
  final now = DateTime.now();
  final currency = NumberFormat.currency(locale: 'es_MX', symbol: '\$');
  final stockById = {for (final p in products) if (p.id != null) p.id!: p.stock};
  final activeIds = <int>{};
  final screenCandidates = <AppNotification>[];

  // Recordatorio de respaldo local: solo cuando ya existen datos reales
  final backupRef = settings.backupReferenceDate;
  if (hasRealData && backupRef != null) {
    final hasPrev = settings.lastBackupAt != null;
    try {
      await NotificationService.scheduleBackupReminder(
        referenceDate: backupRef,
        hasPreviousBackup: hasPrev,
        days: AppSettings.backupReminderDays,
      );
    } catch (_) {}
    if (settings.needsBackupReminderAt(now)) {
      final weekKey = '${now.year}-W${(now.difference(DateTime(now.year, 1, 1)).inDays ~/ 7) + 1}';
      screenCandidates.add(
        AppNotification(
          key: 'backup:$weekKey',
          title: 'Respaldo pendiente',
          message: hasPrev
              ? 'Han pasado ${settings.daysSinceLastBackup} días desde tu último respaldo. Exporta tu archivo ZIP en Ajustes.'
              : 'Llevas ${now.difference(backupRef).inDays} días usando Ventiux sin respaldo. Exporta tu archivo ZIP en Ajustes.',
          type: 'backup',
          createdAt: now,
        ),
      );
    }
  } else {
    try {
      await NotificationService.cancelBackupReminder();
    } catch (_) {}
  }

  for (final sale in allSales) {
    final saleId = sale.id;
    if (saleId == null) continue;
    final customer = sale.customerName?.isNotEmpty == true ? sale.customerName! : 'Cliente general';

    // Recordatorio diario de pedido: por surtir o listo para entregar hasta marcarlo entregado
    if (sale.isPedido) {
      final missingParts = <String>[];
      for (final item in sale.items) {
        final available = stockById[item.productId] ?? 0;
        final missing = item.quantity - available;
        if (missing > 0) missingParts.add('$missing ${item.productName}');
      }
      final title = missingParts.isNotEmpty
          ? 'Pedido por surtir · $customer'
          : 'Pedido listo para entregar · $customer';
      final body = missingParts.isNotEmpty
          ? 'Faltan ${missingParts.take(3).join(', ')} para completar este pedido.'
          : 'Ya tienes stock suficiente para entregar este pedido.';
      activeIds.add(NotificationService.orderNotificationId(saleId));
      try {
        await NotificationService.scheduleOrderReminder(
          saleId: saleId,
          saleDate: sale.dateTime,
          title: title,
          body: body,
        );
      } catch (_) {}
      if (now.difference(sale.dateTime).inDays >= 1) {
        final dayKey = '${now.year}-${now.month}-${now.day}';
        screenCandidates.add(
          AppNotification(
            key: 'orders:$saleId:$dayKey',
            title: title,
            message: body,
            type: 'orders',
            createdAt: now,
          ),
        );
      }
    }

    // Recordatorios de deuda cada 3 días exactos desde sale.dateTime (próximos 4 ciclos)
    if (sale.isPendingPayment) {
      final balance = currency.format(sale.pendingBalance);
      final dates = nextDebtReminderDates(
        sale.dateTime,
        intervalDays: AppSettings.overdueApartadoDays,
        count: 4,
        now: now,
      );
      for (var slot = 0; slot < dates.length; slot++) {
        activeIds.add(NotificationService.debtNotificationId(saleId, slot));
      }
      try {
        await NotificationService.scheduleDebtReminders(
          saleId: saleId,
          customerName: customer,
          formattedBalance: balance,
          dates: dates,
        );
      } catch (_) {}
      final elapsed = now.difference(sale.dateTime).inDays;
      if (elapsed >= AppSettings.overdueApartadoDays) {
        final cycle = elapsed ~/ AppSettings.overdueApartadoDays;
        final shownDays = cycle * AppSettings.overdueApartadoDays;
        screenCandidates.add(
          AppNotification(
            key: 'overdue:$saleId:$cycle',
            title: 'Saldo pendiente · $customer',
            message: 'Debe $balance desde hace $shownDays días.',
            type: 'overdue',
            createdAt: sale.dateTime.add(Duration(days: shownDays)),
          ),
        );
      }
    }
  }

  try {
    await NotificationService.cancelOrphanedReminders(activeIds);
  } catch (_) {}

  await ref.read(notificationsProvider.notifier).syncGenerated(screenCandidates);
}
