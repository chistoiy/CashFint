import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF2196F3);
  static const Color primaryLight = Color(0xFFBBDEFB);
  static const Color primaryDark = Color(0xFF1976D2);
  static const Color secondary = Color(0xFF03A9F4);
  static const Color secondaryLight = Color(0xFFB3E5FC);

  static const Color income = Color(0xFF4CAF50);
  static const Color incomeLight = Color(0xFFC8E6C9);
  static const Color expense = Color(0xFFF44336);
  static const Color expenseLight = Color(0xFFFFCDD2);

  static const Color background = Color(0xFFE0E5EC);
  static const Color surface = Color(0xFFE0E5EC);
  static const Color cardBackground = Color(0xFFE0E5EC);
  
  static const Color neuBackground = Color(0xFFE0E5EC);
  static const Color neuLightShadow = Color(0xFFFFFFFF);
  static const Color neuDarkShadow = Color(0xFFA3B1C6);

  static const Color textPrimary = Color(0xFF2D3436);
  static const Color textSecondary = Color(0xFF636E72);
  static const Color textHint = Color(0xFFB2BEC3);

  static const Color divider = Color(0xFFDFE6E9);
  static const Color border = Color(0xFFDFE6E9);

  static const Color success = Color(0xFF00B894);
  static const Color warning = Color(0xFFFDCB6E);
  static const Color error = Color(0xFFE17055);
  static const Color info = Color(0xFF0984E3);

  static const Color budgetNormal = Color(0xFF00B894);
  static const Color budgetWarning = Color(0xFFFDCB6E);
  static const Color budgetExceeded = Color(0xFFE17055);

  static const List<Color> categoryColors = [
    Color(0xFFE17055),
    Color(0xFF00B894),
    Color(0xFF0984E3),
    Color(0xFF6C5CE7),
    Color(0xFFFDCB6E),
    Color(0xFF00CEC9),
    Color(0xFFFD79A8),
    Color(0xFFA29BFE),
    Color(0xFFFAB1A0),
    Color(0xFF74B9FF),
    Color(0xFF55A3FF),
    Color(0xFFFF7675),
    Color(0xFF81ECEC),
    Color(0xFFDFE6E9),
    Color(0xFFB2BEC3),
    Color(0xFF636E72),
    Color(0xFF2D3436),
    Color(0xFFE84393),
    Color(0xFFD63031),
    Color(0xFF00B894),
  ];

  static Color getCategoryColor(int index) {
    return categoryColors[index % categoryColors.length];
  }
}
