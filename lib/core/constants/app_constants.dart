class AppConstants {
  static const String appName = '笺账';
  static const String appFullName = '笺账-CashFint';
  static const String appVersion = '1.0.0';

  static const double maxAmount = 999999.99;
  static const int maxNoteLength = 50;
  static const int maxTagsPerRecord = 5;
  static const int maxCategoryNameLength = 10;
  static const int maxTemplateNameLength = 20;
  static const int maxTagNameLength = 10;

  static const int recycleBinRetentionDays = 7;
  static const int maxBackupFiles = 10;
  static const int defaultPageSize = 20;

  static const double defaultBudgetAlertThreshold1 = 0.8;
  static const double defaultBudgetAlertThreshold2 = 1.0;

  static const int sessionTimeoutMinutes = 5;
  static const int maxPasswordAttempts = 5;
  static const int lockoutDurationMinutes = 10;

  static const int maxPhotoSizeKB = 500;
  static const int photoQuality = 85;
}

class RouteNames {
  static const String home = '/';
  static const String addRecord = '/add-record';
  static const String editRecord = '/edit-record';
  static const String recordDetail = '/record-detail';
  static const String statistics = '/statistics';
  static const String budget = '/budget';
  static const String settings = '/settings';
  static const String categoryManagement = '/category-management';
  static const String tagManagement = '/tag-management';
  static const String templateManagement = '/template-management';
  static const String backupRestore = '/backup-restore';
  static const String importExport = '/import-export';
  static const String recycleBin = '/recycle-bin';
  static const String operationLog = '/operation-log';
}

class PreferenceKeys {
  static const String isFirstLaunch = 'is_first_launch';
  static const String defaultCurrency = 'default_currency';
  static const String themeMode = 'theme_mode';
  static const String themeColor = 'theme_color';
  static const String isPasswordEnabled = 'is_password_enabled';
  static const String hashedPassword = 'hashed_password';
  static const String lastUnlockTime = 'last_unlock_time';
  static const String failedAttempts = 'failed_attempts';
  static const String lockoutEndTime = 'lockout_end_time';
  static const String isBiometricEnabled = 'is_biometric_enabled';
  static const String reminderEnabled = 'reminder_enabled';
  static const String reminderTime = 'reminder_time';
  static const String reminderDays = 'reminder_days';
  static const String autoBackupEnabled = 'auto_backup_enabled';
  static const String autoBackupFrequency = 'auto_backup_frequency';
  static const String autoBackupTime = 'auto_backup_time';
  static const String defaultRecordType = 'default_record_type';
}
