import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsProvider extends ChangeNotifier {
  static const String _keyThemeMode = 'theme_mode';
  static const String _keyDefaultCurrency = 'default_currency';
  static const String _keyIsPasswordEnabled = 'is_password_enabled';
  static const String _keyIsBiometricEnabled = 'is_biometric_enabled';
  static const String _keyReminderEnabled = 'reminder_enabled';
  static const String _keyReminderTime = 'reminder_time';
  static const String _keyReminderMessage = 'reminder_message';

  ThemeMode _themeMode = ThemeMode.system;
  String _defaultCurrency = 'CNY';
  bool _isPasswordEnabled = false;
  bool _isBiometricEnabled = false;
  bool _reminderEnabled = false;
  String _reminderTime = '20:00';
  String _reminderMessage = '别忘了记录今天的收支哦~';
  bool _isFirstLaunch = true;

  ThemeMode get themeMode => _themeMode;
  String get defaultCurrency => _defaultCurrency;
  bool get isPasswordEnabled => _isPasswordEnabled;
  bool get isBiometricEnabled => _isBiometricEnabled;
  bool get reminderEnabled => _reminderEnabled;
  String get reminderTime => _reminderTime;
  String get reminderMessage => _reminderMessage;
  bool get isFirstLaunch => _isFirstLaunch;

  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();

    _isFirstLaunch = prefs.getBool('is_first_launch') ?? true;
    _themeMode = ThemeMode.values[prefs.getInt(_keyThemeMode) ?? 0];
    _defaultCurrency = prefs.getString(_keyDefaultCurrency) ?? 'CNY';
    _isPasswordEnabled = prefs.getBool(_keyIsPasswordEnabled) ?? false;
    _isBiometricEnabled = prefs.getBool(_keyIsBiometricEnabled) ?? false;
    _reminderEnabled = prefs.getBool(_keyReminderEnabled) ?? false;
    _reminderTime = prefs.getString(_keyReminderTime) ?? '20:00';
    _reminderMessage = prefs.getString(_keyReminderMessage) ?? '别忘了记录今天的收支哦~';

    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyThemeMode, mode.index);
    notifyListeners();
  }

  Future<void> setDefaultCurrency(String currency) async {
    _defaultCurrency = currency;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyDefaultCurrency, currency);
    notifyListeners();
  }

  Future<void> setPasswordEnabled(bool enabled) async {
    _isPasswordEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsPasswordEnabled, enabled);
    notifyListeners();
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    _isBiometricEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsBiometricEnabled, enabled);
    notifyListeners();
  }

  Future<void> setReminderEnabled(bool enabled) async {
    _reminderEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyReminderEnabled, enabled);
    notifyListeners();
  }

  Future<void> setReminderTime(String time) async {
    _reminderTime = time;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyReminderTime, time);
    notifyListeners();
  }

  Future<void> setReminderMessage(String message) async {
    _reminderMessage = message;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyReminderMessage, message);
    notifyListeners();
  }

  Future<void> setFirstLaunchComplete() async {
    _isFirstLaunch = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_first_launch', false);
    notifyListeners();
  }
}
