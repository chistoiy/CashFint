import 'package:intl/intl.dart';

class AppDateUtils {
  static DateTime get today => DateTime.now();

  static DateTime get startOfDay => DateTime(today.year, today.month, today.day);

  static DateTime get endOfDay => startOfDay.add(const Duration(days: 1));

  static DateTime get startOfWeek {
    final now = today;
    return DateTime(now.year, now.month, now.day - (now.weekday - 1));
  }

  static DateTime get endOfWeek => startOfWeek.add(const Duration(days: 7));

  static DateTime get startOfMonth => DateTime(today.year, today.month, 1);

  static DateTime get endOfMonth => DateTime(today.year, today.month + 1, 0);

  static DateTime get startOfYear => DateTime(today.year, 1, 1);

  static DateTime get endOfYear => DateTime(today.year, 12, 31);

  static DateTime get yesterday => startOfDay.subtract(const Duration(days: 1));

  static DateTime get lastWeek => startOfWeek.subtract(const Duration(days: 7));

  static DateTime get lastMonth => DateTime(today.year, today.month - 1, 1);

  static String formatDate(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  static String formatDateCN(DateTime date) {
    return DateFormat('yyyy年MM月dd日').format(date);
  }

  static String formatDateShort(DateTime date) {
    return DateFormat('MM-dd').format(date);
  }

  static String formatDateTime(DateTime date) {
    return DateFormat('yyyy-MM-dd HH:mm').format(date);
  }

  static String formatTime(DateTime date) {
    return DateFormat('HH:mm').format(date);
  }

  static String formatMonth(DateTime date) {
    return DateFormat('yyyy年MM月').format(date);
  }

  static String formatYear(DateTime date) {
    return DateFormat('yyyy年').format(date);
  }

  static String formatRelative(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        if (difference.inMinutes == 0) {
          return '刚刚';
        }
        return '${difference.inMinutes}分钟前';
      }
      return '${difference.inHours}小时前';
    } else if (difference.inDays == 1) {
      return '昨天';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}天前';
    } else if (difference.inDays < 30) {
      return '${(difference.inDays / 7).floor()}周前';
    } else if (difference.inDays < 365) {
      return '${(difference.inDays / 30).floor()}个月前';
    } else {
      return formatDateCN(date);
    }
  }

  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  static bool isToday(DateTime date) {
    return isSameDay(date, today);
  }

  static bool isYesterday(DateTime date) {
    return isSameDay(date, yesterday);
  }

  static bool isThisWeek(DateTime date) {
    return date.isAfter(startOfWeek) && date.isBefore(endOfWeek);
  }

  static bool isThisMonth(DateTime date) {
    return date.year == today.year && date.month == today.month;
  }

  static int daysInMonth(int year, int month) {
    return DateTime(year, month + 1, 0).day;
  }

  static List<DateTime> getDaysInMonth(int year, int month) {
    final days = <DateTime>[];
    final daysCount = daysInMonth(year, month);
    for (var i = 1; i <= daysCount; i++) {
      days.add(DateTime(year, month, i));
    }
    return days;
  }
}
