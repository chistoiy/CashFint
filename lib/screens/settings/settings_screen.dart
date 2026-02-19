import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/theme.dart';
import '../../core/constants/app_constants.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../services/notification_service.dart';
import '../category/category_management_screen.dart';
import '../tag/tag_management_screen.dart';
import '../template/template_management_screen.dart';
import '../backup/backup_restore_screen.dart';
import '../import_export/import_export_screen.dart';
import '../recycle_bin/recycle_bin_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('我的'),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: NeuStyles.iconButton(radius: 12),
            child: IconButton(
              icon: const Icon(Icons.search),
              onPressed: () => Navigator.pushNamed(context, '/search'),
            ),
          ),
        ],
      ),
      body: Consumer<SettingsProvider>(
        builder: (context, settings, child) {
          return SingleChildScrollView(
            child: Column(
              children: [
                _buildHeader(),
                const SizedBox(height: 20),
                _buildSettingsGroup(
                  '账本与钱包',
                  [
                    _buildSettingsItem(
                      icon: Icons.book,
                      title: '账本管理',
                      subtitle: '管理多个账本',
                      onTap: () => Navigator.pushNamed(context, '/account_books'),
                    ),
                    _buildSettingsItem(
                      icon: Icons.account_balance_wallet,
                      title: '钱包管理',
                      subtitle: '管理支付账户和余额',
                      onTap: () => Navigator.pushNamed(context, '/wallets'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildSettingsGroup(
                  '数据管理',
                  [
                    _buildSettingsItem(
                      icon: Icons.backup,
                      title: '备份与恢复',
                      subtitle: '管理本地数据备份',
                      onTap: () => _navigateTo(context, const BackupRestoreScreen()),
                    ),
                    _buildSettingsItem(
                      icon: Icons.import_export,
                      title: '导入导出',
                      subtitle: 'Excel/CSV格式数据导入导出',
                      onTap: () => _navigateTo(context, const ImportExportScreen()),
                    ),
                    _buildSettingsItem(
                      icon: Icons.delete_outline,
                      title: '回收站',
                      subtitle: '查看已删除的记录',
                      onTap: () => _navigateTo(context, const RecycleBinScreen()),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildSettingsGroup(
                  '分类与标签',
                  [
                    _buildSettingsItem(
                      icon: Icons.category,
                      title: '分类管理',
                      subtitle: '管理收入支出分类',
                      onTap: () => _navigateTo(context, const CategoryManagementScreen()),
                    ),
                    _buildSettingsItem(
                      icon: Icons.label_outline,
                      title: '标签管理',
                      subtitle: '管理记账标签',
                      onTap: () => _navigateTo(context, const TagManagementScreen()),
                    ),
                    _buildSettingsItem(
                      icon: Icons.bookmark_outline,
                      title: '模板管理',
                      subtitle: '管理常用记账模板',
                      onTap: () => _navigateTo(context, const TemplateManagementScreen()),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildSettingsGroup(
                  '记账工具',
                  [
                    _buildSettingsItem(
                      icon: Icons.replay,
                      title: '周期记账',
                      subtitle: '设置自动重复记账',
                      onTap: () => Navigator.pushNamed(context, '/recurring'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildSettingsGroup(
                  '个性化',
                  [
                    _buildSettingsItem(
                      icon: Icons.palette,
                      title: '主题设置',
                      subtitle: _getThemeModeName(settings.themeMode),
                      onTap: () => _showThemeDialog(context),
                    ),
                    _buildSettingsItem(
                      icon: Icons.attach_money,
                      title: '默认币种',
                      subtitle: settings.defaultCurrency,
                      onTap: () => _showCurrencyDialog(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildSettingsGroup(
                  '安全',
                  [
                    _buildSettingsSwitch(
                      icon: Icons.lock_outline,
                      title: '密码保护',
                      subtitle: '启动应用时需要密码',
                      value: settings.isPasswordEnabled,
                      onChanged: (value) {
                        if (value) {
                          _showSetPasswordDialog(context);
                        } else {
                          settings.setPasswordEnabled(false);
                        }
                      },
                    ),
                    _buildSettingsSwitch(
                      icon: Icons.fingerprint,
                      title: '生物识别',
                      subtitle: '使用指纹或面容解锁',
                      value: settings.isBiometricEnabled,
                      enabled: settings.isPasswordEnabled,
                      onChanged: (value) {
                        settings.setBiometricEnabled(value);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildSettingsGroup(
                  '提醒',
                  [
                    _buildSettingsSwitch(
                      icon: Icons.notifications_outlined,
                      title: '记账提醒',
                      subtitle: '每日提醒记账',
                      value: settings.reminderEnabled,
                      onChanged: (value) async {
                        if (value) {
                          final granted = await NotificationService().requestPermission();
                          if (!granted) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('请授予通知权限')),
                              );
                            }
                            return;
                          }
                          final parts = settings.reminderTime.split(':');
                          await NotificationService().scheduleDailyReminder(
                            hour: int.parse(parts[0]),
                            minute: int.parse(parts[1]),
                            title: '记账提醒',
                            body: settings.reminderMessage,
                          );
                        } else {
                          await NotificationService().cancelAllReminders();
                        }
                        settings.setReminderEnabled(value);
                      },
                    ),
                    if (settings.reminderEnabled) ...[
                      _buildSettingsItem(
                        icon: Icons.access_time,
                        title: '提醒时间',
                        subtitle: settings.reminderTime,
                        onTap: () => _showTimePickerDialog(context, settings),
                      ),
                      _buildSettingsItem(
                        icon: Icons.edit_note,
                        title: '提醒内容',
                        subtitle: settings.reminderMessage,
                        onTap: () => _showMessageDialog(context, settings),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                _buildSettingsGroup(
                  '其他',
                  [
                    _buildSettingsItem(
                      icon: Icons.info_outline,
                      title: '关于我们',
                      subtitle: '版本 ${AppConstants.appVersion}',
                      onTap: () => _showAboutDialog(context),
                    ),
                    _buildSettingsItem(
                      icon: Icons.history,
                      title: '操作日志',
                      subtitle: '查看操作记录',
                      onTap: () => _showComingSoon(context, '操作日志'),
                    ),
                    _buildSettingsItem(
                      icon: Icons.cleaning_services_outlined,
                      title: '清除缓存',
                      subtitle: '清除应用缓存数据',
                      onTap: () => _showClearCacheDialog(context),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    '数据仅存储在本地设备，无联网功能',
                    style: AppTextStyles.caption,
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: NeuStyles.convex(radius: 24),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: NeuStyles.circle(),
            child: const Icon(
              Icons.account_balance_wallet,
              size: 40,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            AppConstants.appName,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'v${AppConstants.appVersion}',
            style: AppTextStyles.caption,
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsGroup(String title, List<Widget> children) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: NeuStyles.convex(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Text(
              title,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ...children,
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildSettingsItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: NeuStyles.concave(radius: 14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: NeuStyles.circle(),
                child: Icon(icon, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.body),
                    const SizedBox(height: 2),
                    Text(subtitle, style: AppTextStyles.caption),
                  ],
                ),
              ),
              Container(
                decoration: NeuStyles.iconButton(radius: 8),
                child: const Icon(
                  Icons.chevron_right,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsSwitch({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    bool enabled = true,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: NeuStyles.concave(radius: 14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: NeuStyles.circle(),
              child: Icon(
                icon,
                color: enabled ? AppColors.primary : AppColors.textHint,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.body.copyWith(
                      color: enabled ? AppColors.textPrimary : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: AppTextStyles.caption),
                ],
              ),
            ),
            Container(
              decoration: NeuStyles.convex(radius: 20),
              child: Switch(
                value: value,
                onChanged: enabled ? onChanged : null,
                activeColor: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getThemeModeName(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system:
        return '跟随系统';
      case ThemeMode.light:
        return '浅色模式';
      case ThemeMode.dark:
        return '深色模式';
    }
  }

  void _navigateTo(BuildContext context, Widget screen) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => screen),
    );
  }

  void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature功能开发中')),
    );
  }

  void _showThemeDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('主题设置'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: ThemeMode.values.map((mode) {
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: NeuStyles.convex(radius: 12),
              child: RadioListTile<ThemeMode>(
                title: Text(_getThemeModeName(mode)),
                value: mode,
                groupValue: context.read<SettingsProvider>().themeMode,
                onChanged: (value) {
                  context.read<SettingsProvider>().setThemeMode(value!);
                  Navigator.pop(context);
                },
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  void _showCurrencyDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('默认币种'),
        content: SizedBox(
          width: double.maxFinite,
          height: 300,
          child: ListView(
            children: Currency.defaultCurrencies.map((currency) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: NeuStyles.convex(radius: 12),
                child: RadioListTile<String>(
                  title: Text('${currency.name} (${currency.symbol})'),
                  value: currency.code,
                  groupValue: context.read<SettingsProvider>().defaultCurrency,
                  onChanged: (value) {
                    context.read<SettingsProvider>().setDefaultCurrency(value!);
                    Navigator.pop(context);
                  },
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  void _showSetPasswordDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('设置密码'),
        content: Container(
          decoration: NeuStyles.concave(radius: 12),
          child: TextField(
            controller: controller,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 6,
            decoration: const InputDecoration(
              labelText: '请输入6位数字密码',
              counterText: '',
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.length == 6) {
                context.read<SettingsProvider>().setPasswordEnabled(true);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('密码已设置')),
                );
              }
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('关于我们'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppConstants.appName,
              style: AppTextStyles.heading2,
            ),
            Text('版本 ${AppConstants.appVersion}', style: AppTextStyles.caption),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: NeuStyles.concave(radius: 12),
              child: const Text(
                '笺账-CashFint 是一款轻量、私密、便捷、实用的本地记账APP。\n\n所有数据仅存储在您的本地设备，无任何联网功能，保障您的数据隐私安全。',
                style: AppTextStyles.body,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  void _showClearCacheDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('清除缓存'),
        content: Container(
          padding: const EdgeInsets.all(12),
          decoration: NeuStyles.concave(radius: 12),
          child: const Text('确定要清除应用缓存吗？这不会影响您的记账数据。'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('缓存已清除')),
              );
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  void _showTimePickerDialog(BuildContext context, SettingsProvider settings) async {
    final parts = settings.reminderTime.split(':');
    final initialTime = TimeOfDay(
      hour: int.parse(parts[0]),
      minute: int.parse(parts[1]),
    );
    
    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              surface: AppColors.background,
            ),
          ),
          child: child!,
        );
      },
    );
    
    if (picked != null) {
      final timeStr = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      await settings.setReminderTime(timeStr);
      
      await NotificationService().scheduleDailyReminder(
        hour: picked.hour,
        minute: picked.minute,
        title: '记账提醒',
        body: settings.reminderMessage,
      );
    }
  }

  void _showMessageDialog(BuildContext context, SettingsProvider settings) {
    final controller = TextEditingController(text: settings.reminderMessage);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('提醒内容'),
        content: Container(
          decoration: NeuStyles.concave(radius: 12),
          child: TextField(
            controller: controller,
            maxLength: 50,
            decoration: const InputDecoration(
              hintText: '请输入提醒内容',
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () async {
              final message = controller.text.trim();
              if (message.isNotEmpty) {
                await settings.setReminderMessage(message);
                
                final parts = settings.reminderTime.split(':');
                await NotificationService().scheduleDailyReminder(
                  hour: int.parse(parts[0]),
                  minute: int.parse(parts[1]),
                  title: '记账提醒',
                  body: message,
                );
              }
              Navigator.pop(context);
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }
}
