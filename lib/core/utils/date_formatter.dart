import 'package:intl/intl.dart';

// Formatea fechas de ventas en texto relativo o fecha legible en español
class DateFormatterHelper {
  static String formatRelativeOrFriendly(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    final isToday = now.year == date.year && now.month == date.month && now.day == date.day;
    final timeStr = DateFormat('hh:mm a').format(date);

    if (difference.inSeconds < 60 && difference.inSeconds >= 0) {
      return 'Hace un momento';
    }
    if (difference.inMinutes < 60 && difference.inMinutes >= 1) {
      return 'Hace ${difference.inMinutes} ${difference.inMinutes == 1 ? "minuto" : "minutos"}';
    }
    if (isToday) {
      return 'Hoy a las $timeStr';
    }

    final yesterday = now.subtract(const Duration(days: 1));
    final isYesterday = yesterday.year == date.year && yesterday.month == date.month && yesterday.day == date.day;
    if (isYesterday) {
      return 'Ayer a las $timeStr';
    }
    if (difference.inDays < 7 && difference.inDays > 1) {
      return 'Hace ${difference.inDays} días ($timeStr)';
    }
    return DateFormat('d MMM y, hh:mm a', 'es').format(date);
  }
}
