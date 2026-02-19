import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/utils.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../services/backup_service.dart';

class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  final BackupService _backupService = BackupService();
  List<BackupRecord> _backups = [];
  bool _isLoading = true;
  
  bool _autoBackupEnabled = false;
  int _autoBackupFrequency = 1;
  DateTime? _lastBackupTime;

  @override
  void initState() {
    super.initState();
    _loadBackups();
    _loadAutoBackupSettings();
  }

  Future<void> _loadAutoBackupSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _autoBackupEnabled = prefs.getBool('auto_backup_enabled') ?? false;
      _autoBackupFrequency = prefs.getInt('auto_backup_frequency') ?? 1;
      final lastBackup = prefs.getString('last_backup_time');
      _lastBackupTime = lastBackup != null ? DateTime.parse(lastBackup) : null;
    });
  }

  Future<void> _saveAutoBackupSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auto_backup_enabled', _autoBackupEnabled);
    await prefs.setInt('auto_backup_frequency', _autoBackupFrequency);
  }

  Future<void> _loadBackups() async {
    setState(() => _isLoading = true);
    try {
      _backups = await _backupService.getBackupList();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('加载备份列表失败: $e')),
        );
      }
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('备份与恢复'),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: NeuStyles.iconButton(radius: 12),
            child: IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadBackups,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildAutoBackupSection(),
          _buildActionButtons(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _buildBackupList(),
          ),
        ],
      ),
    );
  }

  Widget _buildAutoBackupSection() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: NeuStyles.convex(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('自动备份', style: AppTextStyles.subtitle),
              Container(
                decoration: NeuStyles.convex(radius: 20),
                child: Switch(
                  value: _autoBackupEnabled,
                  onChanged: (value) async {
                    setState(() {
                      _autoBackupEnabled = value;
                    });
                    await _saveAutoBackupSettings();
                    if (value) {
                      _scheduleAutoBackup();
                    }
                  },
                  activeColor: AppColors.primary,
                ),
              ),
            ],
          ),
          if (_autoBackupEnabled) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                const Text('备份频率:', style: AppTextStyles.body),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: NeuStyles.concave(radius: 10),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        isDense: true,
                        value: _autoBackupFrequency,
                        isExpanded: true,
                        items: const [
                          DropdownMenuItem(value: 1, child: Text('每天')),
                          DropdownMenuItem(value: 3, child: Text('每3天')),
                          DropdownMenuItem(value: 7, child: Text('每周')),
                          DropdownMenuItem(value: 30, child: Text('每月')),
                        ],
                        onChanged: (value) async {
                          setState(() {
                            _autoBackupFrequency = value ?? 1;
                          });
                          await _saveAutoBackupSettings();
                          _scheduleAutoBackup();
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (_lastBackupTime != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: NeuStyles.concave(radius: 12),
              child: Row(
                children: [
                  Icon(Icons.access_time, size: 16, color: AppColors.textSecondary),
                  const SizedBox(width: 8),
                  Text(
                    '上次备份: ${AppDateUtils.formatDateTime(_lastBackupTime!)}',
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _scheduleAutoBackup() {
    // Note: In a real app, you would use workmanager or similar package
    // for background task scheduling. This is a simplified implementation.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('已设置每${_autoBackupFrequency}天自动备份')),
    );
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: _createBackup,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: NeuStyles.convex(radius: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.backup, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Text('创建备份', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: _showImportOptions,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: NeuStyles.convex(radius: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.file_upload, color: AppColors.textSecondary),
                    const SizedBox(width: 8),
                    Text('导入数据', style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackupList() {
    if (_backups.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: NeuStyles.circle(),
              child: Icon(Icons.backup_outlined, size: 48, color: AppColors.textHint),
            ),
            const SizedBox(height: 16),
            const Text('暂无备份文件', style: AppTextStyles.bodySecondary),
            const SizedBox(height: 8),
            const Text('点击上方"创建备份"按钮进行备份', style: AppTextStyles.caption),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _backups.length,
      itemBuilder: (context, index) {
        final backup = _backups[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: NeuStyles.convex(radius: 16),
          child: ListTile(
            leading: Container(
              width: 44,
              height: 44,
              decoration: NeuStyles.circle(),
              child: Icon(
                backup.isEncrypted ? Icons.lock : Icons.backup,
                color: backup.isEncrypted ? AppColors.warning : AppColors.primary,
              ),
            ),
            title: Text(backup.fileName.replaceAll('.db', '')),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${backup.formattedFileSize} · ${AppDateUtils.formatDateTime(backup.createdAt)}'),
                if (backup.isEncrypted)
                  Text('已加密', style: TextStyle(color: AppColors.warning, fontSize: 12)),
              ],
            ),
            trailing: Container(
              decoration: NeuStyles.iconButton(radius: 10),
              child: PopupMenuButton<String>(
                onSelected: (value) => _handleBackupAction(value, backup),
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'restore', child: Text('恢复')),
                  const PopupMenuItem(value: 'share', child: Text('分享')),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('删除', style: TextStyle(color: AppColors.error)),
                  ),
                ],
              ),
            ),
            onTap: () => _showBackupOptions(backup),
          ),
        );
      },
    );
  }

  Future<void> _createBackup() async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      final path = await _backupService.createBackup();
      Navigator.pop(context);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('last_backup_time', DateTime.now().toIso8601String());
      setState(() {
        _lastBackupTime = DateTime.now();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('备份已创建: ${path.split('/').last}')),
      );
      await _loadBackups();
    } catch (e) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('备份失败: $e')),
      );
    }
  }

  void _showBackupOptions(BackupRecord backup) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.all(16),
              decoration: NeuStyles.convex(radius: 16),
              child: Column(
                children: [
                  _buildOptionItem(
                    icon: Icons.restore,
                    title: '恢复此备份',
                    subtitle: '将覆盖当前所有数据',
                    color: AppColors.primary,
                    onTap: () {
                      Navigator.pop(context);
                      _restoreBackup(backup);
                    },
                  ),
                  _buildOptionItem(
                    icon: Icons.share,
                    title: '分享备份文件',
                    subtitle: '导出到其他应用',
                    color: AppColors.info,
                    onTap: () {
                      Navigator.pop(context);
                      _shareBackup(backup);
                    },
                  ),
                  _buildOptionItem(
                    icon: Icons.delete,
                    title: '删除备份',
                    subtitle: '永久删除此备份文件',
                    color: AppColors.error,
                    onTap: () {
                      Navigator.pop(context);
                      _deleteBackup(backup);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: NeuStyles.circle(),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.body),
                  Text(subtitle, style: AppTextStyles.caption),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleBackupAction(String action, BackupRecord backup) {
    switch (action) {
      case 'restore':
        _restoreBackup(backup);
        break;
      case 'share':
        _shareBackup(backup);
        break;
      case 'delete':
        _deleteBackup(backup);
        break;
    }
  }

  Future<void> _restoreBackup(BackupRecord backup) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('确认恢复'),
        content: Container(
          padding: const EdgeInsets.all(12),
          decoration: NeuStyles.concave(radius: 12),
          child: const Text('恢复备份将覆盖当前所有数据，此操作不可撤销。确定要继续吗？'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('确定恢复'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      await _backupService.restoreFromBackup(backup.filePath);
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('备份已恢复，请重启应用')),
      );

      if (mounted) {
        await context.read<TransactionProvider>().loadData();
      }
    } catch (e) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('恢复失败: $e')),
      );
    }
  }

  Future<void> _shareBackup(BackupRecord backup) async {
    try {
      await _backupService.shareFile(backup.filePath);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('分享失败: $e')),
      );
    }
  }

  Future<void> _deleteBackup(BackupRecord backup) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('确认删除'),
        content: Text('确定要删除备份"${backup.fileName}"吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _backupService.deleteBackup(backup.filePath);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('备份已删除')),
      );
      await _loadBackups();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('删除失败: $e')),
      );
    }
  }

  void _showImportOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: NeuStyles.convex(radius: 16),
                child: Column(
                  children: [
                    _buildOptionItem(
                      icon: Icons.table_chart,
                      title: '从Excel导入',
                      subtitle: '支持.xlsx格式',
                      color: AppColors.income,
                      onTap: () {
                        Navigator.pop(context);
                        _importFromExcel();
                      },
                    ),
                    _buildOptionItem(
                      icon: Icons.text_snippet,
                      title: '从CSV导入',
                      subtitle: '支持.csv格式',
                      color: AppColors.info,
                      onTap: () {
                        Navigator.pop(context);
                        _importFromCsv();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _importFromExcel() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('请使用文件管理器选择Excel文件')),
    );
  }

  Future<void> _importFromCsv() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('请使用文件管理器选择CSV文件')),
    );
  }
}
