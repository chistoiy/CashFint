import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/utils.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../services/backup_service.dart';

class ImportExportScreen extends StatefulWidget {
  const ImportExportScreen({super.key});

  @override
  State<ImportExportScreen> createState() => _ImportExportScreenState();
}

class _ImportExportScreenState extends State<ImportExportScreen> {
  final BackupService _backupService = BackupService();
  bool _isExporting = false;
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('导入导出'),
      ),
      body: Consumer<TransactionProvider>(
        builder: (context, provider, child) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildExportSection(provider),
                const SizedBox(height: 24),
                _buildImportSection(),
                const SizedBox(height: 24),
                _buildDataInfo(provider),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildExportSection(TransactionProvider provider) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.income.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.file_upload, color: AppColors.income),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('导出数据', style: AppTextStyles.subtitle),
                      Text('将账单导出为Excel或CSV格式', style: AppTextStyles.caption),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _selectStartDate(),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('开始日期', style: AppTextStyles.caption),
                          Text(
                            _startDate != null
                                ? AppDateUtils.formatDateShort(_startDate!)
                                : '全部',
                            style: AppTextStyles.body,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () => _selectEndDate(),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('结束日期', style: AppTextStyles.caption),
                          Text(
                            _endDate != null
                                ? AppDateUtils.formatDateShort(_endDate!)
                                : '全部',
                            style: AppTextStyles.body,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isExporting
                        ? null
                        : () => _exportToExcel(provider),
                    icon: const Icon(Icons.table_chart),
                    label: const Text('导出Excel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isExporting
                        ? null
                        : () => _exportToCsv(provider),
                    icon: const Icon(Icons.text_snippet),
                    label: const Text('导出CSV'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImportSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.info.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.file_download, color: AppColors.info),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('导入数据', style: AppTextStyles.subtitle),
                      Text('从Excel或CSV文件导入账单', style: AppTextStyles.caption),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              '导入说明：',
              style: AppTextStyles.body,
            ),
            const SizedBox(height: 8),
            const Text(
              '1. 文件第一行为表头，需包含：日期、类型、分类、金额、备注、标签\n'
              '2. 日期格式：YYYY-MM-DD\n'
              '3. 类型：收入 或 支出\n'
              '4. 分类需与已有分类名称匹配',
              style: AppTextStyles.caption,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _importFromExcel(),
                    icon: const Icon(Icons.table_chart),
                    label: const Text('导入Excel'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.info,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _importFromCsv(),
                    icon: const Icon(Icons.text_snippet),
                    label: const Text('导入CSV'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataInfo(TransactionProvider provider) {
    final totalRecords = provider.transactions.length;
    final totalIncome = provider.transactions
        .where((t) => t.type == RecordType.income)
        .fold<double>(0, (sum, t) => sum + t.amount);
    final totalExpense = provider.transactions
        .where((t) => t.type == RecordType.expense)
        .fold<double>(0, (sum, t) => sum + t.amount);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('数据统计', style: AppTextStyles.subtitle),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    '总记录数',
                    totalRecords.toString(),
                    AppColors.primary,
                  ),
                ),
                Expanded(
                  child: _buildStatItem(
                    '总收入',
                    '¥${NumberUtils.formatCompact(totalIncome)}',
                    AppColors.income,
                  ),
                ),
                Expanded(
                  child: _buildStatItem(
                    '总支出',
                    '¥${NumberUtils.formatCompact(totalExpense)}',
                    AppColors.expense,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 4),
        Text(label, style: AppTextStyles.caption),
      ],
    );
  }

  Future<void> _selectStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _startDate = picked);
    }
  }

  Future<void> _selectEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _endDate = picked);
    }
  }

  List<TransactionRecord> _filterRecords(TransactionProvider provider) {
    var records = provider.transactions.where((t) => !t.isDeleted).toList();

    if (_startDate != null) {
      records = records.where((t) => t.date.isAfter(_startDate!)).toList();
    }
    if (_endDate != null) {
      records = records.where((t) => t.date.isBefore(_endDate!.add(const Duration(days: 1)))).toList();
    }

    return records;
  }

  Future<void> _exportToExcel(TransactionProvider provider) async {
    setState(() => _isExporting = true);
    try {
      final records = _filterRecords(provider);
      if (records.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('没有可导出的记录')),
        );
        return;
      }

      final path = await _backupService.exportToExcel(records, provider.categories);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('已导出 ${records.length} 条记录'),
          action: SnackBarAction(
            label: '分享',
            onPressed: () => _backupService.shareFile(path),
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('导出失败: $e')),
      );
    } finally {
      setState(() => _isExporting = false);
    }
  }

  Future<void> _exportToCsv(TransactionProvider provider) async {
    setState(() => _isExporting = true);
    try {
      final records = _filterRecords(provider);
      if (records.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('没有可导出的记录')),
        );
        return;
      }

      final path = await _backupService.exportToCsv(records, provider.categories);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('已导出 ${records.length} 条记录'),
          action: SnackBarAction(
            label: '分享',
            onPressed: () => _backupService.shareFile(path),
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('导出失败: $e')),
      );
    } finally {
      setState(() => _isExporting = false);
    }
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
