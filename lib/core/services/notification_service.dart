import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

// Servicio de recordatorios locales programados en hora local del dispositivo
class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static const int backupReminderId = 2001;
  static const int orderIdBase = 40000;
  static const int debtIdBase = 300000;

  static int orderNotificationId(int saleId) => orderIdBase + saleId;
  static int debtNotificationId(int saleId, int slot) => debtIdBase + (saleId * 10) + slot;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'ventiux_reminders',
      'Recordatorios de Ventiux',
      channelDescription: 'Recordatorios programados de respaldo, pedidos y saldos pendientes',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  static Future<void> _ensureInitialized() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      ),
    );
    await _plugin.initialize(settings);
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();
    _initialized = true;
  }

  static tz.TZDateTime _toUtcSchedule(DateTime localTime) => tz.TZDateTime.from(localTime.toUtc(), tz.UTC);

  // Recordatorio de respaldo local a 14 días a las 10:00 AM desde el último respaldo o primer uso
  static Future<void> scheduleBackupReminder({
    required DateTime referenceDate,
    required bool hasPreviousBackup,
    int days = 14,
  }) async {
    await _ensureInitialized();
    await _plugin.cancel(backupReminderId);
    final now = DateTime.now();
    var target = DateTime(referenceDate.year, referenceDate.month, referenceDate.day + days, 10, 0);
    if (!target.isAfter(now)) {
      target = DateTime(now.year, now.month, now.day + 1, 10, 0);
    }
    final body = hasPreviousBackup
        ? 'Han pasado $days días desde tu último respaldo. Exporta tu archivo ZIP en Ajustes.'
        : 'Llevas $days días usando Ventiux sin respaldo. Exporta tu archivo ZIP en Ajustes.';
    await _plugin.zonedSchedule(
      backupReminderId,
      'Respaldo pendiente',
      body,
      _toUtcSchedule(target),
      _details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  // Recordatorio diario de pedido a la hora en que se creó hasta marcarlo entregado o eliminarlo
  static Future<void> scheduleOrderReminder({
    required int saleId,
    required DateTime saleDate,
    required String title,
    required String body,
  }) async {
    await _ensureInitialized();
    final id = orderNotificationId(saleId);
    await _plugin.cancel(id);
    final now = DateTime.now();
    var target = saleDate.add(const Duration(days: 1));
    if (!target.isAfter(now)) {
      target = DateTime(now.year, now.month, now.day, saleDate.hour, saleDate.minute);
      if (!target.isAfter(now)) target = target.add(const Duration(days: 1));
    }
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      _toUtcSchedule(target),
      _details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  // Recordatorios de saldo pendiente en múltiplos exactos de 3 días desde el cobro original
  static Future<void> scheduleDebtReminders({
    required int saleId,
    required String customerName,
    required String formattedBalance,
    required List<({DateTime scheduledAt, int daysElapsed})> dates,
  }) async {
    await _ensureInitialized();
    for (var slot = 0; slot < 4; slot++) {
      await _plugin.cancel(debtNotificationId(saleId, slot));
    }
    for (var slot = 0; slot < dates.length && slot < 4; slot++) {
      final entry = dates[slot];
      await _plugin.zonedSchedule(
        debtNotificationId(saleId, slot),
        'Saldo pendiente · $customerName',
        'Debe $formattedBalance desde hace ${entry.daysElapsed} días.',
        _toUtcSchedule(entry.scheduledAt),
        _details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  static Future<void> cancelBackupReminder() async {
    await _ensureInitialized();
    await _plugin.cancel(backupReminderId);
  }

  // Cancela alarmas programadas de tickets que ya fueron entregados, liquidados o eliminados
  static Future<void> cancelOrphanedReminders(Set<int> activeIds) async {
    await _ensureInitialized();
    final pending = await _plugin.pendingNotificationRequests();
    for (final req in pending) {
      final isManaged = req.id >= orderIdBase;
      if (isManaged && !activeIds.contains(req.id)) {
        await _plugin.cancel(req.id);
      }
    }
  }
}
