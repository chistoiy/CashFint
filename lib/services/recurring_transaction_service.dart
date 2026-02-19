import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';

class RecurringTransactionService {
  static final RecurringTransactionService _instance = RecurringTransactionService._internal();
  factory RecurringTransactionService() => _instance;
  RecurringTransactionService._internal();

  final DatabaseService _db = DatabaseService();

  Future<List<RecurringTransaction>> getDueRecurringTransactions() async {
    final all = await _db.getAllRecurringTransactions();
    final now = DateTime.now();
    
    return all.where((r) {
      if (!r.isEnabled) return false;
      if (r.nextOccurrence == null) return false;
      if (r.nextOccurrence!.isAfter(now)) return false;
      if (r.endDate != null && r.endDate!.isBefore(now)) return false;
      if (r.maxOccurrences != null && r.currentOccurrences >= r.maxOccurrences!) return false;
      return true;
    }).toList();
  }

  Future<void> processDueTransactions() async {
    final dueTransactions = await getDueRecurringTransactions();
    
    for (var recurring in dueTransactions) {
      await _executeRecurringTransaction(recurring);
    }
    
    if (dueTransactions.isNotEmpty) {
      await NotificationService().showInstantNotification(
        title: '周期记账已执行',
        body: '已自动创建 ${dueTransactions.length} 条记账记录',
      );
    }
  }

  Future<void> _executeRecurringTransaction(RecurringTransaction recurring) async {
    final now = DateTime.now();
    
    final record = TransactionRecord(
      id: const Uuid().v4(),
      type: recurring.type,
      amount: recurring.amount,
      categoryId: recurring.categoryId,
      walletId: recurring.walletId,
      accountBookId: recurring.accountBookId,
      date: now,
      note: '${recurring.name} (周期记账)\n${recurring.note ?? ''}',
      tagIds: recurring.tagIds,
      createdAt: now,
      updatedAt: now,
    );
    
    await _db.insertTransaction(record);
    
    final nextOccurrence = recurring.calculateNextOccurrence();
    final updated = recurring.copyWith(
      currentOccurrences: recurring.currentOccurrences + 1,
      nextOccurrence: nextOccurrence,
      updatedAt: now,
    );
    
    await _db.updateRecurringTransaction(updated);
    
    if (recurring.walletId != null) {
      final wallet = await _db.getWalletById(recurring.walletId!);
      if (wallet != null) {
        final newBalance = recurring.type == RecordType.income
            ? wallet.currentBalance + recurring.amount
            : wallet.currentBalance - recurring.amount;
        await _db.updateWallet(wallet.copyWith(
          currentBalance: newBalance,
          updatedAt: now,
        ));
      }
    }
  }

  Future<void> scheduleNextReminder() async {
    final all = await _db.getAllRecurringTransactions();
    final enabled = all.where((r) => r.isEnabled && r.nextOccurrence != null).toList();
    
    if (enabled.isEmpty) return;
    
    enabled.sort((a, b) => a.nextOccurrence!.compareTo(b.nextOccurrence!));
    final next = enabled.first;
    
    if (next.nextOccurrence != null) {
      final scheduledDate = next.nextOccurrence!;
      final now = DateTime.now();
      
      if (scheduledDate.isAfter(now)) {
        await NotificationService().showInstantNotification(
          title: '周期记账提醒',
          body: '下次周期记账将于 ${_formatDate(scheduledDate)} 执行',
        );
      }
    }
  }

  String _formatDate(DateTime date) {
    return '${date.month}月${date.day}日 ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  Future<void> checkAndProcessOnStartup() async {
    await processDueTransactions();
  }
}
