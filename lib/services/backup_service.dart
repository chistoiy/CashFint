import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:excel/excel.dart';
import 'package:csv/csv.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import '../models/models.dart';
import '../core/utils/date_utils.dart';
import 'database_service.dart';

class BackupService {
  static final BackupService _instance = BackupService._internal();
  factory BackupService() => _instance;
  BackupService._internal();

  Future<String> get _backupDir async {
    final appDir = await getApplicationDocumentsDirectory();
    final backupDir = Directory('${appDir.path}/backups');
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }
    return backupDir.path;
  }

  Future<String> createBackup({String? password}) async {
    final db = await DatabaseService().database;
    final dbPath = db.path;

    final backupDir = await _backupDir;
    final timestamp = DateTime.now();
    final fileName = 'cashfint_backup_${timestamp.year}${timestamp.month.toString().padLeft(2, '0')}${timestamp.day.toString().padLeft(2, '0')}_${timestamp.hour.toString().padLeft(2, '0')}${timestamp.minute.toString().padLeft(2, '0')}${timestamp.second.toString().padLeft(2, '0')}.db';

    final backupPath = '$backupDir/$fileName';

    final dbFile = File(dbPath);
    await dbFile.copy(backupPath);

    return backupPath;
  }

  Future<List<BackupRecord>> getBackupList() async {
    final backupDir = await _backupDir;
    final dir = Directory(backupDir);

    if (!await dir.exists()) {
      return [];
    }

    final files = await dir.list().where((f) => f.path.endsWith('.db')).toList();
    final records = <BackupRecord>[];

    for (var file in files) {
      final stat = await file.stat();
      final fileName = p.basename(file.path);

      records.add(BackupRecord(
        id: fileName.replaceAll('.db', ''),
        filePath: file.path,
        fileName: fileName,
        fileSize: stat.size,
        isEncrypted: false,
        createdAt: stat.modified,
      ));
    }

    records.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return records;
  }

  Future<void> restoreFromBackup(String backupPath, {String? password}) async {
    final db = await DatabaseService().database;
    await db.close();

    final dbPath = await getDatabasesPath();
    final appDbPath = p.join(dbPath, 'cashfint.db');

    final backupFile = File(backupPath);
    if (!await backupFile.exists()) {
      throw Exception('备份文件不存在');
    }

    await backupFile.copy(appDbPath);
  }

  Future<void> deleteBackup(String backupPath) async {
    final file = File(backupPath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<String> exportToExcel(List<TransactionRecord> records, List<Category> categories) async {
    final excel = Excel.createExcel();
    final sheet = excel['Sheet1'];

    sheet.appendRow([TextCellValue('日期'), TextCellValue('类型'), TextCellValue('分类'), TextCellValue('金额'), TextCellValue('备注'), TextCellValue('标签')]);

    for (var record in records) {
      final category = categories.firstWhere(
        (c) => c.id == record.categoryId,
        orElse: () => Category(
          id: '',
          name: '未知',
          type: 0,
          iconName: 'more_horiz',
          color: Color(0xFF000000),
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );

      sheet.appendRow([
        TextCellValue(AppDateUtils.formatDate(record.date)),
        TextCellValue(record.type == RecordType.income ? '收入' : '支出'),
        TextCellValue(category.name),
        DoubleCellValue(record.amount),
        TextCellValue(record.note ?? ''),
        TextCellValue(record.tagIds.join(', ')),
      ]);
    }

    final dir = await getApplicationDocumentsDirectory();
    final fileName = 'cashfint_export_${DateTime.now().millisecondsSinceEpoch}.xlsx';
    final filePath = '${dir.path}/$fileName';

    final bytes = excel.encode();
    if (bytes != null) {
      final file = File(filePath);
      await file.writeAsBytes(bytes);
    }

    return filePath;
  }

  Future<String> exportToCsv(List<TransactionRecord> records, List<Category> categories) async {
    final rows = <List<dynamic>>[
      ['日期', '类型', '分类', '金额', '备注', '标签'],
    ];

    for (var record in records) {
      final category = categories.firstWhere(
        (c) => c.id == record.categoryId,
        orElse: () => Category(
          id: '',
          name: '未知',
          type: 0,
          iconName: 'more_horiz',
          color: Color(0xFF000000),
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );

      rows.add([
        AppDateUtils.formatDate(record.date),
        record.type == RecordType.income ? '收入' : '支出',
        category.name,
        record.amount,
        record.note ?? '',
        record.tagIds.join(', '),
      ]);
    }

    final csv = const ListToCsvConverter().convert(rows);

    final dir = await getApplicationDocumentsDirectory();
    final fileName = 'cashfint_export_${DateTime.now().millisecondsSinceEpoch}.csv';
    final filePath = '${dir.path}/$fileName';

    final file = File(filePath);
    await file.writeAsString(csv);

    return filePath;
  }

  Future<List<TransactionRecord>> importFromExcel(String filePath, List<Category> categories) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw Exception('文件不存在');
    }

    final bytes = await file.readAsBytes();
    final excel = Excel.decodeBytes(bytes);

    final records = <TransactionRecord>[];
    final sheet = excel.tables.values.first;

    for (var i = 1; i < sheet.maxRows; i++) {
      final row = sheet.rows[i];
      if (row.isEmpty) continue;

      try {
        final dateStr = row[0]?.value?.toString() ?? '';
        final typeStr = row[1]?.value?.toString() ?? '支出';
        final categoryName = row[2]?.value?.toString() ?? '';
        final amountStr = row[3]?.value?.toString() ?? '0';
        final note = row[4]?.value?.toString() ?? '';
        final tags = row[5]?.value?.toString() ?? '';

        final type = typeStr == '收入' ? RecordType.income : RecordType.expense;
        final amount = double.tryParse(amountStr) ?? 0;
        final date = DateTime.tryParse(dateStr) ?? DateTime.now();

        final category = categories.firstWhere(
          (c) => c.name == categoryName && c.type == type.index,
          orElse: () => categories.firstWhere((c) => c.type == type.index),
        );

        final record = TransactionRecord(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          type: type,
          amount: amount,
          categoryId: category.id,
          date: date,
          note: note.isEmpty ? null : note,
          tagIds: tags.isEmpty ? [] : tags.split(','),
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        records.add(record);
      } catch (e) {
        continue;
      }
    }

    return records;
  }

  Future<List<TransactionRecord>> importFromCsv(String filePath, List<Category> categories) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw Exception('文件不存在');
    }

    final content = await file.readAsString();
    final rows = const CsvToListConverter().convert(content);

    final records = <TransactionRecord>[];

    for (var i = 1; i < rows.length; i++) {
      final row = rows[i];
      if (row.isEmpty) continue;

      try {
        final dateStr = row[0]?.toString() ?? '';
        final typeStr = row[1]?.toString() ?? '支出';
        final categoryName = row[2]?.toString() ?? '';
        final amountStr = row[3]?.toString() ?? '0';
        final note = row[4]?.toString() ?? '';
        final tags = row[5]?.toString() ?? '';

        final type = typeStr == '收入' ? RecordType.income : RecordType.expense;
        final amount = double.tryParse(amountStr) ?? 0;
        final date = DateTime.tryParse(dateStr) ?? DateTime.now();

        final category = categories.firstWhere(
          (c) => c.name == categoryName && c.type == type.index,
          orElse: () => categories.firstWhere((c) => c.type == type.index),
        );

        final record = TransactionRecord(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          type: type,
          amount: amount,
          categoryId: category.id,
          date: date,
          note: note.isEmpty ? null : note,
          tagIds: tags.isEmpty ? [] : tags.split(','),
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        records.add(record);
      } catch (e) {
        continue;
      }
    }

    return records;
  }

  Future<void> shareFile(String filePath) async {
    await Share.shareXFiles([XFile(filePath)]);
  }
}
