import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/models.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  static Database? _database;

  factory DatabaseService() => _instance;

  DatabaseService._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'cashfint.db');

    return await openDatabase(
      path,
      version: 6,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE account_books (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        iconName TEXT NOT NULL,
        color INTEGER NOT NULL,
        description TEXT,
        isDefault INTEGER DEFAULT 0,
        isEncrypted INTEGER DEFAULT 0,
        encryptedPassword TEXT,
        sortOrder INTEGER DEFAULT 0,
        isHidden INTEGER DEFAULT 0,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE wallets (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        iconName TEXT NOT NULL,
        color INTEGER NOT NULL,
        initialBalance REAL DEFAULT 0,
        currentBalance REAL DEFAULT 0,
        description TEXT,
        isDefault INTEGER DEFAULT 0,
        sortOrder INTEGER DEFAULT 0,
        isHidden INTEGER DEFAULT 0,
        currency TEXT DEFAULT 'CNY',
        isEncrypted INTEGER DEFAULT 0,
        encryptedPassword TEXT,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE wallet_transfers (
        id TEXT PRIMARY KEY,
        fromWalletId TEXT NOT NULL,
        toWalletId TEXT NOT NULL,
        amount REAL NOT NULL,
        note TEXT,
        date TEXT NOT NULL,
        createdAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        type INTEGER NOT NULL,
        amount REAL NOT NULL,
        categoryId TEXT NOT NULL,
        date TEXT NOT NULL,
        note TEXT,
        tagIds TEXT,
        photoPath TEXT,
        templateId TEXT,
        repeatType INTEGER DEFAULT 0,
        repeatEndDate TEXT,
        repeatCount INTEGER,
        repeatGroupId TEXT,
        isMarked INTEGER DEFAULT 0,
        markNote TEXT,
        accountBookId TEXT,
        walletId TEXT,
        toWalletId TEXT,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL,
        isDeleted INTEGER DEFAULT 0,
        deletedAt TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type INTEGER NOT NULL,
        iconName TEXT NOT NULL,
        color INTEGER NOT NULL,
        sortOrder INTEGER DEFAULT 0,
        isDefault INTEGER DEFAULT 0,
        isHidden INTEGER DEFAULT 0,
        customIconPath TEXT,
        accountBookId TEXT,
        parentId TEXT,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE tags (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        sortOrder INTEGER DEFAULT 0,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE templates (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type INTEGER NOT NULL,
        amount REAL,
        categoryId TEXT,
        tagIds TEXT,
        note TEXT,
        accountBookId TEXT,
        walletId TEXT,
        sortOrder INTEGER DEFAULT 0,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE budgets (
        id TEXT PRIMARY KEY,
        budgetType INTEGER NOT NULL,
        amount REAL NOT NULL,
        categoryId TEXT,
        accountBookId TEXT,
        walletId TEXT,
        year INTEGER NOT NULL,
        month INTEGER,
        alertThreshold1 REAL DEFAULT 0.8,
        alertThreshold2 REAL DEFAULT 1.0,
        isEnabled INTEGER DEFAULT 1,
        carryOverEnabled INTEGER DEFAULT 0,
        blockOnExceed INTEGER DEFAULT 0,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE operation_logs (
        id TEXT PRIMARY KEY,
        type INTEGER NOT NULL,
        description TEXT NOT NULL,
        isSuccess INTEGER DEFAULT 1,
        errorMessage TEXT,
        createdAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE recurring_transactions (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type INTEGER NOT NULL,
        amount REAL NOT NULL,
        categoryId TEXT NOT NULL,
        walletId TEXT,
        accountBookId TEXT,
        recurrenceType INTEGER NOT NULL,
        recurrenceInterval INTEGER DEFAULT 1,
        recurrenceDay INTEGER,
        startDate TEXT NOT NULL,
        endDate TEXT,
        maxOccurrences INTEGER,
        currentOccurrences INTEGER DEFAULT 0,
        nextOccurrence TEXT,
        note TEXT,
        tagIds TEXT,
        isEnabled INTEGER DEFAULT 1,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_transactions_date ON transactions(date)
    ''');
    await db.execute('''
      CREATE INDEX idx_transactions_type ON transactions(type)
    ''');
    await db.execute('''
      CREATE INDEX idx_transactions_category ON transactions(categoryId)
    ''');
    await db.execute('''
      CREATE INDEX idx_transactions_deleted ON transactions(isDeleted, deletedAt)
    ''');
    await db.execute('''
      CREATE INDEX idx_transactions_account_book ON transactions(accountBookId)
    ''');
    await db.execute('''
      CREATE INDEX idx_transactions_wallet ON transactions(walletId)
    ''');

    await _insertDefaultData(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS account_books (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          iconName TEXT NOT NULL,
          color INTEGER NOT NULL,
          description TEXT,
          isDefault INTEGER DEFAULT 0,
          isEncrypted INTEGER DEFAULT 0,
          encryptedPassword TEXT,
          sortOrder INTEGER DEFAULT 0,
          isHidden INTEGER DEFAULT 0,
          createdAt TEXT NOT NULL,
          updatedAt TEXT NOT NULL
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS wallets (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          iconName TEXT NOT NULL,
          color INTEGER NOT NULL,
          initialBalance REAL DEFAULT 0,
          currentBalance REAL DEFAULT 0,
          description TEXT,
          isDefault INTEGER DEFAULT 0,
          sortOrder INTEGER DEFAULT 0,
          isHidden INTEGER DEFAULT 0,
          currency TEXT DEFAULT 'CNY',
          createdAt TEXT NOT NULL,
          updatedAt TEXT NOT NULL
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS wallet_transfers (
          id TEXT PRIMARY KEY,
          fromWalletId TEXT NOT NULL,
          toWalletId TEXT NOT NULL,
          amount REAL NOT NULL,
          note TEXT,
          date TEXT NOT NULL,
          createdAt TEXT NOT NULL
        )
      ''');

      try {
        await db.execute('ALTER TABLE transactions ADD COLUMN accountBookId TEXT');
      } catch (e) {}
      try {
        await db.execute('ALTER TABLE transactions ADD COLUMN walletId TEXT');
      } catch (e) {}
      try {
        await db.execute('ALTER TABLE transactions ADD COLUMN toWalletId TEXT');
      } catch (e) {}
      try {
        await db.execute('ALTER TABLE categories ADD COLUMN accountBookId TEXT');
      } catch (e) {}
      try {
        await db.execute('ALTER TABLE templates ADD COLUMN accountBookId TEXT');
      } catch (e) {}
      try {
        await db.execute('ALTER TABLE templates ADD COLUMN walletId TEXT');
      } catch (e) {}
      try {
        await db.execute('ALTER TABLE budgets ADD COLUMN accountBookId TEXT');
      } catch (e) {}
      try {
        await db.execute('ALTER TABLE budgets ADD COLUMN walletId TEXT');
      } catch (e) {}

      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_transactions_account_book ON transactions(accountBookId)
      ''');
      await db.execute('''
        CREATE INDEX IF NOT EXISTS idx_transactions_wallet ON transactions(walletId)
      ''');

      await _insertDefaultAccountBookAndWallets(db);
    }
    
    if (oldVersion < 3) {
      try {
        await db.execute('ALTER TABLE categories ADD COLUMN parentId TEXT');
      } catch (e) {}
      
      await db.execute('''
        CREATE TABLE IF NOT EXISTS recurring_transactions (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          type INTEGER NOT NULL,
          amount REAL NOT NULL,
          categoryId TEXT NOT NULL,
          walletId TEXT,
          accountBookId TEXT,
          recurrenceType INTEGER NOT NULL,
          recurrenceInterval INTEGER DEFAULT 1,
          recurrenceDay INTEGER,
          startDate TEXT NOT NULL,
          endDate TEXT,
          maxOccurrences INTEGER,
          currentOccurrences INTEGER DEFAULT 0,
          nextOccurrence TEXT,
          note TEXT,
          tagIds TEXT,
          isEnabled INTEGER DEFAULT 1,
          createdAt TEXT NOT NULL,
          updatedAt TEXT NOT NULL
        )
      ''');
    }
    
    if (oldVersion < 4) {
      try {
        await db.execute('ALTER TABLE wallets ADD COLUMN isEncrypted INTEGER DEFAULT 0');
      } catch (e) {}
      try {
        await db.execute('ALTER TABLE wallets ADD COLUMN encryptedPassword TEXT');
      } catch (e) {}
    }
    
    if (oldVersion < 5) {
      try {
        await db.execute('ALTER TABLE wallets ADD COLUMN isEncrypted INTEGER DEFAULT 0');
      } catch (e) {}
      try {
        await db.execute('ALTER TABLE wallets ADD COLUMN encryptedPassword TEXT');
      } catch (e) {}
      try {
        await db.execute('ALTER TABLE account_books ADD COLUMN isEncrypted INTEGER DEFAULT 0');
      } catch (e) {}
      try {
        await db.execute('ALTER TABLE account_books ADD COLUMN encryptedPassword TEXT');
      } catch (e) {}
    }
    
    if (oldVersion < 6) {
      try {
        await db.execute('ALTER TABLE wallets ADD COLUMN isEncrypted INTEGER DEFAULT 0');
      } catch (e) {}
      try {
        await db.execute('ALTER TABLE wallets ADD COLUMN encryptedPassword TEXT');
      } catch (e) {}
    }
  }

  Future<void> _insertDefaultData(Database db) async {
    await _insertDefaultAccountBookAndWallets(db);
    await _insertDefaultCategories(db);
  }

  Future<void> _insertDefaultAccountBookAndWallets(Database db) async {
    final now = DateTime.now().toIso8601String();

    final existingBooks = await db.query('account_books', where: 'isDefault = ?', whereArgs: [1]);
    if (existingBooks.isEmpty) {
      await db.insert('account_books', {
        'id': 'default_book',
        'name': '默认账本',
        'iconName': 'book',
        'color': 0xFF4CAF50,
        'description': '个人日常记账',
        'isDefault': 1,
        'isEncrypted': 0,
        'sortOrder': 0,
        'isHidden': 0,
        'createdAt': now,
        'updatedAt': now,
      });
    }

    final existingWallets = await db.query('wallets', where: 'isDefault = ?', whereArgs: [1]);
    if (existingWallets.isEmpty) {
      final defaultWallets = [
        {'id': 'wallet_cash', 'name': '现金', 'iconName': 'payments', 'color': 0xFF4CAF50},
        {'id': 'wallet_bank', 'name': '银行卡', 'iconName': 'account_balance', 'color': 0xFF2196F3},
        {'id': 'wallet_alipay', 'name': '支付宝', 'iconName': 'account_balance_wallet', 'color': 0xFF00BCD4},
        {'id': 'wallet_wechat', 'name': '微信', 'iconName': 'chat', 'color': 0xFF4CAF50},
      ];

      for (var i = 0; i < defaultWallets.length; i++) {
        final wallet = defaultWallets[i];
        await db.insert('wallets', {
          'id': wallet['id'],
          'name': wallet['name'],
          'iconName': wallet['iconName'],
          'color': wallet['color'],
          'initialBalance': 0,
          'currentBalance': 0,
          'isDefault': 1,
          'sortOrder': i,
          'isHidden': 0,
          'currency': 'CNY',
          'createdAt': now,
          'updatedAt': now,
        });
      }
    }
  }

  Future<void> _insertDefaultCategories(Database db) async {
    final now = DateTime.now().toIso8601String();

    final expenseCategories = [
      {'name': '餐饮', 'iconName': 'restaurant', 'color': 0xFFFF6B6B},
      {'name': '交通', 'iconName': 'directions_car', 'color': 0xFF4ECDC4},
      {'name': '购物', 'iconName': 'shopping_bag', 'color': 0xFF45B7D1},
      {'name': '房租', 'iconName': 'home', 'color': 0xFF96CEB4},
      {'name': '娱乐', 'iconName': 'movie', 'color': 0xFFDDA0DD},
      {'name': '其他', 'iconName': 'more_horiz', 'color': 0xFFB8B8B8},
    ];

    final incomeCategories = [
      {'name': '工资', 'iconName': 'account_balance_wallet', 'color': 0xFF2ECC71},
      {'name': '兼职', 'iconName': 'work', 'color': 0xFF3498DB},
      {'name': '理财', 'iconName': 'trending_up', 'color': 0xFF9B59B6},
      {'name': '红包', 'iconName': 'card_giftcard', 'color': 0xFFE74C3C},
      {'name': '其他', 'iconName': 'more_horiz', 'color': 0xFFB8B8B8},
    ];

    for (var i = 0; i < expenseCategories.length; i++) {
      final cat = expenseCategories[i];
      final existing = await db.query('categories', where: 'name = ? AND type = ?', whereArgs: [cat['name'], RecordType.expense.index]);
      if (existing.isEmpty) {
        await db.insert('categories', {
          'id': 'expense_${i + 1}',
          'name': cat['name'],
          'type': RecordType.expense.index,
          'iconName': cat['iconName'],
          'color': cat['color'],
          'sortOrder': i,
          'isDefault': 1,
          'isHidden': 0,
          'createdAt': now,
          'updatedAt': now,
        });
      }
    }

    for (var i = 0; i < incomeCategories.length; i++) {
      final cat = incomeCategories[i];
      final existing = await db.query('categories', where: 'name = ? AND type = ?', whereArgs: [cat['name'], RecordType.income.index]);
      if (existing.isEmpty) {
        await db.insert('categories', {
          'id': 'income_${i + 1}',
          'name': cat['name'],
          'type': RecordType.income.index,
          'iconName': cat['iconName'],
          'color': cat['color'],
          'sortOrder': i,
          'isDefault': 1,
          'isHidden': 0,
          'createdAt': now,
          'updatedAt': now,
        });
      }
    }
  }

  Future<String> insertAccountBook(AccountBook book) async {
    final db = await database;
    await db.insert('account_books', book.toMap());
    return book.id;
  }

  Future<List<AccountBook>> getAllAccountBooks({bool? isHidden}) async {
    final db = await database;
    final conditions = <String>[];
    final args = <dynamic>[];

    if (isHidden != null) {
      conditions.add('isHidden = ?');
      args.add(isHidden ? 1 : 0);
    }

    String whereClause = conditions.isNotEmpty ? 'WHERE ${conditions.join(' AND ')}' : '';

    final maps = await db.rawQuery('''
      SELECT * FROM account_books 
      $whereClause 
      ORDER BY sortOrder ASC
    ''', args);

    return maps.map((map) => AccountBook.fromMap(map)).toList();
  }

  Future<AccountBook?> getAccountBookById(String id) async {
    final db = await database;
    final maps = await db.query(
      'account_books',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return AccountBook.fromMap(maps.first);
  }

  Future<int> updateAccountBook(AccountBook book) async {
    final db = await database;
    return await db.update(
      'account_books',
      book.toMap(),
      where: 'id = ?',
      whereArgs: [book.id],
    );
  }

  Future<int> deleteAccountBook(String id) async {
    final db = await database;
    return await db.delete(
      'account_books',
      where: 'id = ? AND isDefault = 0',
      whereArgs: [id],
    );
  }

  Future<String> insertWallet(Wallet wallet) async {
    final db = await database;
    await db.insert('wallets', wallet.toMap());
    return wallet.id;
  }

  Future<List<Wallet>> getAllWallets({bool? isHidden}) async {
    final db = await database;
    final conditions = <String>[];
    final args = <dynamic>[];

    if (isHidden != null) {
      conditions.add('isHidden = ?');
      args.add(isHidden ? 1 : 0);
    }

    String whereClause = conditions.isNotEmpty ? 'WHERE ${conditions.join(' AND ')}' : '';

    final maps = await db.rawQuery('''
      SELECT * FROM wallets 
      $whereClause 
      ORDER BY sortOrder ASC
    ''', args);

    return maps.map((map) => Wallet.fromMap(map)).toList();
  }

  Future<Wallet?> getWalletById(String id) async {
    final db = await database;
    final maps = await db.query(
      'wallets',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return Wallet.fromMap(maps.first);
  }

  Future<int> updateWallet(Wallet wallet) async {
    final db = await database;
    return await db.update(
      'wallets',
      wallet.toMap(),
      where: 'id = ?',
      whereArgs: [wallet.id],
    );
  }

  Future<int> deleteWallet(String id) async {
    final db = await database;
    return await db.delete(
      'wallets',
      where: 'id = ? AND isDefault = 0',
      whereArgs: [id],
    );
  }

  Future<String> insertWalletTransfer(WalletTransfer transfer) async {
    final db = await database;
    await db.insert('wallet_transfers', transfer.toMap());

    final fromWallet = await getWalletById(transfer.fromWalletId);
    final toWallet = await getWalletById(transfer.toWalletId);

    if (fromWallet != null) {
      await updateWallet(fromWallet.copyWith(
        currentBalance: fromWallet.currentBalance - transfer.amount,
        updatedAt: DateTime.now(),
      ));
    }

    if (toWallet != null) {
      await updateWallet(toWallet.copyWith(
        currentBalance: toWallet.currentBalance + transfer.amount,
        updatedAt: DateTime.now(),
      ));
    }

    return transfer.id;
  }

  Future<List<WalletTransfer>> getWalletTransfers({
    String? walletId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final db = await database;
    final conditions = <String>[];
    final args = <dynamic>[];

    if (walletId != null) {
      conditions.add('(fromWalletId = ? OR toWalletId = ?)');
      args.add(walletId);
      args.add(walletId);
    }
    if (startDate != null) {
      conditions.add('date >= ?');
      args.add(startDate.toIso8601String());
    }
    if (endDate != null) {
      conditions.add('date <= ?');
      args.add(endDate.toIso8601String());
    }

    String whereClause = conditions.isNotEmpty ? 'WHERE ${conditions.join(' AND ')}' : '';

    final maps = await db.rawQuery('''
      SELECT * FROM wallet_transfers 
      $whereClause 
      ORDER BY date DESC
    ''', args);

    return maps.map((map) => WalletTransfer.fromMap(map)).toList();
  }

  Future<String> insertTransaction(TransactionRecord record) async {
    final db = await database;
    await db.insert('transactions', record.toMap());

    if (record.walletId != null && !record.isTransfer) {
      final wallet = await getWalletById(record.walletId!);
      if (wallet != null) {
        double newBalance = wallet.currentBalance;
        if (record.type == RecordType.income) {
          newBalance += record.amount;
        } else if (record.type == RecordType.expense) {
          newBalance -= record.amount;
        }
        await updateWallet(wallet.copyWith(
          currentBalance: newBalance,
          updatedAt: DateTime.now(),
        ));
      }
    }

    return record.id;
  }

  Future<List<TransactionRecord>> getAllTransactions({
    DateTime? startDate,
    DateTime? endDate,
    RecordType? type,
    String? categoryId,
    String? tagId,
    String? accountBookId,
    String? walletId,
    bool? isDeleted,
    int? limit,
    int? offset,
  }) async {
    final db = await database;
    final conditions = <String>[];
    final args = <dynamic>[];

    if (startDate != null) {
      conditions.add('date >= ?');
      args.add(startDate.toIso8601String());
    }
    if (endDate != null) {
      conditions.add('date <= ?');
      args.add(endDate.toIso8601String());
    }
    if (type != null) {
      conditions.add('type = ?');
      args.add(type.index);
    }
    if (categoryId != null) {
      conditions.add('categoryId = ?');
      args.add(categoryId);
    }
    if (tagId != null) {
      conditions.add('tagIds LIKE ?');
      args.add('%$tagId%');
    }
    if (accountBookId != null) {
      conditions.add('accountBookId = ?');
      args.add(accountBookId);
    }
    if (walletId != null) {
      conditions.add('walletId = ?');
      args.add(walletId);
    }
    if (isDeleted != null) {
      conditions.add('isDeleted = ?');
      args.add(isDeleted ? 1 : 0);
    }

    String whereClause = conditions.isNotEmpty ? 'WHERE ${conditions.join(' AND ')}' : '';
    String limitClause = limit != null ? 'LIMIT $limit' : '';
    String offsetClause = offset != null ? 'OFFSET $offset' : '';

    final maps = await db.rawQuery('''
      SELECT * FROM transactions 
      $whereClause 
      ORDER BY date DESC, createdAt DESC 
      $limitClause $offsetClause
    ''', args);

    return maps.map((map) => TransactionRecord.fromMap(map)).toList();
  }

  Future<TransactionRecord?> getTransactionById(String id) async {
    final db = await database;
    final maps = await db.query(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return TransactionRecord.fromMap(maps.first);
  }

  Future<int> updateTransaction(TransactionRecord record) async {
    final db = await database;
    return await db.update(
      'transactions',
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  Future<int> deleteTransaction(String id, {bool permanent = false}) async {
    final db = await database;
    if (permanent) {
      return await db.delete(
        'transactions',
        where: 'id = ?',
        whereArgs: [id],
      );
    } else {
      return await db.update(
        'transactions',
        {
          'isDeleted': 1,
          'deletedAt': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    }
  }

  Future<int> restoreTransaction(String id) async {
    final db = await database;
    return await db.update(
      'transactions',
      {
        'isDeleted': 0,
        'deletedAt': null,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> permanentlyDeleteOldRecords() async {
    final db = await database;
    final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
    return await db.delete(
      'transactions',
      where: 'isDeleted = 1 AND deletedAt < ?',
      whereArgs: [sevenDaysAgo.toIso8601String()],
    );
  }

  Future<String> insertCategory(Category category) async {
    final db = await database;
    await db.insert('categories', category.toMap());
    return category.id;
  }

  Future<List<Category>> getAllCategories({
    int? type,
    bool? isHidden,
    String? accountBookId,
  }) async {
    final db = await database;
    final conditions = <String>[];
    final args = <dynamic>[];

    if (type != null) {
      conditions.add('type = ?');
      args.add(type);
    }
    if (isHidden != null) {
      conditions.add('isHidden = ?');
      args.add(isHidden ? 1 : 0);
    }
    if (accountBookId != null) {
      conditions.add('(accountBookId IS NULL OR accountBookId = ?)');
      args.add(accountBookId);
    }

    String whereClause = conditions.isNotEmpty ? 'WHERE ${conditions.join(' AND ')}' : '';

    final maps = await db.rawQuery('''
      SELECT * FROM categories 
      $whereClause 
      ORDER BY sortOrder ASC
    ''', args);

    return maps.map((map) => Category.fromMap(map)).toList();
  }

  Future<Category?> getCategoryById(String id) async {
    final db = await database;
    final maps = await db.query(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return Category.fromMap(maps.first);
  }

  Future<int> updateCategory(Category category) async {
    final db = await database;
    return await db.update(
      'categories',
      category.toMap(),
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  Future<int> deleteCategory(String id) async {
    final db = await database;
    
    final defaultCategory = await db.query(
      'categories',
      where: 'isDefault = 1 AND type = (SELECT type FROM categories WHERE id = ?)',
      whereArgs: [id],
      limit: 1,
    );
    
    if (defaultCategory.isNotEmpty) {
      final defaultId = defaultCategory.first['id'] as String;
      await db.update(
        'transactions',
        {'categoryId': defaultId},
        where: 'categoryId = ?',
        whereArgs: [id],
      );
    }
    
    await db.update(
      'templates',
      {'categoryId': null},
      where: 'categoryId = ?',
      whereArgs: [id],
    );
    
    return await db.delete(
      'categories',
      where: 'id = ? AND isDefault = 0',
      whereArgs: [id],
    );
  }

  Future<String> insertTag(Tag tag) async {
    final db = await database;
    await db.insert('tags', tag.toMap());
    return tag.id;
  }

  Future<List<Tag>> getAllTags() async {
    final db = await database;
    final maps = await db.query('tags', orderBy: 'sortOrder ASC');
    return maps.map((map) => Tag.fromMap(map)).toList();
  }

  Future<int> updateTag(Tag tag) async {
    final db = await database;
    return await db.update(
      'tags',
      tag.toMap(),
      where: 'id = ?',
      whereArgs: [tag.id],
    );
  }

  Future<int> deleteTag(String id) async {
    final db = await database;
    return await db.delete(
      'tags',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<String> insertTemplate(TransactionTemplate template) async {
    final db = await database;
    await db.insert('templates', template.toMap());
    return template.id;
  }

  Future<List<TransactionTemplate>> getAllTemplates({RecordType? type, String? accountBookId}) async {
    final db = await database;
    final conditions = <String>[];
    final args = <dynamic>[];

    if (type != null) {
      conditions.add('type = ?');
      args.add(type.index);
    }
    if (accountBookId != null) {
      conditions.add('(accountBookId IS NULL OR accountBookId = ?)');
      args.add(accountBookId);
    }

    String whereClause = conditions.isNotEmpty ? 'WHERE ${conditions.join(' AND ')}' : '';

    final maps = await db.rawQuery('''
      SELECT * FROM templates 
      $whereClause 
      ORDER BY sortOrder ASC
    ''', args);

    return maps.map((map) => TransactionTemplate.fromMap(map)).toList();
  }

  Future<int> updateTemplate(TransactionTemplate template) async {
    final db = await database;
    return await db.update(
      'templates',
      template.toMap(),
      where: 'id = ?',
      whereArgs: [template.id],
    );
  }

  Future<int> deleteTemplate(String id) async {
    final db = await database;
    return await db.delete(
      'templates',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<String> insertBudget(Budget budget) async {
    final db = await database;
    await db.insert('budgets', budget.toMap());
    return budget.id;
  }

  Future<List<Budget>> getAllBudgets({
    int? year,
    int? month,
    BudgetType? budgetType,
    String? accountBookId,
    String? walletId,
  }) async {
    final db = await database;
    final conditions = <String>[];
    final args = <dynamic>[];

    if (year != null) {
      conditions.add('year = ?');
      args.add(year);
    }
    if (month != null) {
      conditions.add('month = ?');
      args.add(month);
    }
    if (budgetType != null) {
      conditions.add('budgetType = ?');
      args.add(budgetType.index);
    }
    if (accountBookId != null) {
      conditions.add('accountBookId = ?');
      args.add(accountBookId);
    }
    if (walletId != null) {
      conditions.add('walletId = ?');
      args.add(walletId);
    }

    String whereClause = conditions.isNotEmpty ? 'WHERE ${conditions.join(' AND ')}' : '';

    final maps = await db.rawQuery('''
      SELECT * FROM budgets 
      $whereClause 
      ORDER BY year DESC, month DESC
    ''', args);

    return maps.map((map) => Budget.fromMap(map)).toList();
  }

  Future<Budget?> getBudgetForMonth(int year, int month, {String? categoryId, String? accountBookId, String? walletId}) async {
    final db = await database;
    final conditions = ['year = ?', 'month = ?', 'isEnabled = 1'];
    final args = <dynamic>[year, month];

    if (categoryId != null) {
      conditions.add('categoryId = ?');
      args.add(categoryId);
    }
    if (accountBookId != null) {
      conditions.add('accountBookId = ?');
      args.add(accountBookId);
    }
    if (walletId != null) {
      conditions.add('walletId = ?');
      args.add(walletId);
    }

    final maps = await db.query(
      'budgets',
      where: conditions.join(' AND '),
      whereArgs: args,
    );
    if (maps.isEmpty) return null;
    return Budget.fromMap(maps.first);
  }

  Future<int> updateBudget(Budget budget) async {
    final db = await database;
    return await db.update(
      'budgets',
      budget.toMap(),
      where: 'id = ?',
      whereArgs: [budget.id],
    );
  }

  Future<int> deleteBudget(String id) async {
    final db = await database;
    return await db.delete(
      'budgets',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> logOperation(OperationLog log) async {
    final db = await database;
    await db.insert('operation_logs', log.toMap());
  }

  Future<List<OperationLog>> getOperationLogs({
    DateTime? startDate,
    DateTime? endDate,
    int? limit,
  }) async {
    final db = await database;
    final conditions = <String>[];
    final args = <dynamic>[];

    if (startDate != null) {
      conditions.add('createdAt >= ?');
      args.add(startDate.toIso8601String());
    }
    if (endDate != null) {
      conditions.add('createdAt <= ?');
      args.add(endDate.toIso8601String());
    }

    String whereClause = conditions.isNotEmpty ? 'WHERE ${conditions.join(' AND ')}' : '';
    String limitClause = limit != null ? 'LIMIT $limit' : '';

    final maps = await db.rawQuery('''
      SELECT * FROM operation_logs 
      $whereClause 
      ORDER BY createdAt DESC 
      $limitClause
    ''', args);

    return maps.map((map) => OperationLog.fromMap(map)).toList();
  }

  Future<Map<String, double>> getDailySummary(DateTime date, {String? accountBookId, String? walletId}) async {
    final db = await database;
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final conditions = ['date >= ?', 'date < ?', 'isDeleted = 0'];
    final args = <dynamic>[startOfDay.toIso8601String(), endOfDay.toIso8601String()];

    if (accountBookId != null) {
      conditions.add('accountBookId = ?');
      args.add(accountBookId);
    }
    if (walletId != null) {
      conditions.add('walletId = ?');
      args.add(walletId);
    }

    final maps = await db.rawQuery('''
      SELECT type, SUM(amount) as total
      FROM transactions
      WHERE ${conditions.join(' AND ')}
      GROUP BY type
    ''', args);

    double income = 0;
    double expense = 0;

    for (var map in maps) {
      if (map['type'] == 0) {
        income = (map['total'] as double?) ?? 0;
      } else if (map['type'] == 1) {
        expense = (map['total'] as double?) ?? 0;
      }
    }

    return {
      'income': income,
      'expense': expense,
      'balance': income - expense,
    };
  }

  Future<List<Map<String, dynamic>>> getCategoryStats({
    required DateTime startDate,
    required DateTime endDate,
    RecordType? type,
    String? accountBookId,
    String? walletId,
  }) async {
    final db = await database;
    final conditions = [
      't.date >= ?',
      't.date < ?',
      't.isDeleted = 0',
    ];
    final args = <dynamic>[
      startDate.toIso8601String(),
      endDate.toIso8601String(),
    ];

    if (type != null) {
      conditions.add('t.type = ?');
      args.add(type.index);
    }
    if (accountBookId != null) {
      conditions.add('t.accountBookId = ?');
      args.add(accountBookId);
    }
    if (walletId != null) {
      conditions.add('t.walletId = ?');
      args.add(walletId);
    }

    final maps = await db.rawQuery('''
      SELECT c.id, c.name, c.iconName, c.color, c.type, 
             SUM(t.amount) as total, COUNT(t.id) as count
      FROM transactions t
      INNER JOIN categories c ON t.categoryId = c.id
      WHERE ${conditions.join(' AND ')}
      GROUP BY c.id
      ORDER BY total DESC
    ''', args);

    return maps;
  }

  Future<List<Map<String, dynamic>>> getTrendData({
    required DateTime startDate,
    required DateTime endDate,
    String? accountBookId,
    String? walletId,
  }) async {
    final db = await database;
    final conditions = ['date >= ?', 'date < ?', 'isDeleted = 0'];
    final args = <dynamic>[startDate.toIso8601String(), endDate.toIso8601String()];

    if (accountBookId != null) {
      conditions.add('accountBookId = ?');
      args.add(accountBookId);
    }
    if (walletId != null) {
      conditions.add('walletId = ?');
      args.add(walletId);
    }

    final maps = await db.rawQuery('''
      SELECT date(date) as day, type, SUM(amount) as total
      FROM transactions
      WHERE ${conditions.join(' AND ')}
      GROUP BY day, type
      ORDER BY day ASC
    ''', args);

    return maps;
  }

  Future<double> getTotalExpenseForMonth(int year, int month, {String? categoryId, String? accountBookId, String? walletId}) async {
    final db = await database;
    final startDate = DateTime(year, month, 1);
    final endDate = DateTime(year, month + 1, 1);

    final conditions = [
      'date >= ?',
      'date < ?',
      'type = ?',
      'isDeleted = 0',
    ];
    final args = <dynamic>[
      startDate.toIso8601String(),
      endDate.toIso8601String(),
      RecordType.expense.index,
    ];

    if (categoryId != null) {
      conditions.add('categoryId = ?');
      args.add(categoryId);
    }
    if (accountBookId != null) {
      conditions.add('accountBookId = ?');
      args.add(accountBookId);
    }
    if (walletId != null) {
      conditions.add('walletId = ?');
      args.add(walletId);
    }

    final maps = await db.rawQuery('''
      SELECT SUM(amount) as total
      FROM transactions
      WHERE ${conditions.join(' AND ')}
    ''', args);

    return (maps.first['total'] as double?) ?? 0;
  }

  Future<List<TransactionRecord>> searchTransactions(String query, {String? accountBookId}) async {
    final db = await database;
    final conditions = ['isDeleted = 0', '(note LIKE ? OR amount LIKE ? OR tagIds LIKE ?)'];
    final args = <dynamic>['%$query%', '%$query%', '%$query%'];

    if (accountBookId != null) {
      conditions.add('accountBookId = ?');
      args.add(accountBookId);
    }

    final maps = await db.rawQuery('''
      SELECT * FROM transactions
      WHERE ${conditions.join(' AND ')}
      ORDER BY date DESC
      LIMIT 100
    ''', args);

    return maps.map((map) => TransactionRecord.fromMap(map)).toList();
  }

  Future<void> clearAllData({bool keepCategories = true}) async {
    final db = await database;
    await db.delete('transactions');
    await db.delete('tags');
    await db.delete('templates');
    await db.delete('budgets');
    await db.delete('operation_logs');
    await db.delete('wallet_transfers');
    if (!keepCategories) {
      await db.delete('categories');
      await _insertDefaultCategories(db);
    }
  }

  Future<void> recalculateWalletBalances() async {
    final db = await database;
    final wallets = await getAllWallets();

    for (var wallet in wallets) {
      final incomeMaps = await db.rawQuery('''
        SELECT SUM(amount) as total FROM transactions 
        WHERE walletId = ? AND type = ? AND isDeleted = 0
      ''', [wallet.id, RecordType.income.index]);
      final expenseMaps = await db.rawQuery('''
        SELECT SUM(amount) as total FROM transactions 
        WHERE walletId = ? AND type = ? AND isDeleted = 0
      ''', [wallet.id, RecordType.expense.index]);

      final income = (incomeMaps.first['total'] as double?) ?? 0;
      final expense = (expenseMaps.first['total'] as double?) ?? 0;

      await updateWallet(wallet.copyWith(
        currentBalance: wallet.initialBalance + income - expense,
        updatedAt: DateTime.now(),
      ));
    }
  }

  Future<String> insertRecurringTransaction(RecurringTransaction recurring) async {
    final db = await database;
    await db.insert('recurring_transactions', recurring.toMap());
    return recurring.id;
  }

  Future<List<RecurringTransaction>> getAllRecurringTransactions({bool? isEnabled}) async {
    final db = await database;
    final conditions = <String>[];
    final args = <dynamic>[];

    if (isEnabled != null) {
      conditions.add('isEnabled = ?');
      args.add(isEnabled ? 1 : 0);
    }

    final maps = await db.query(
      'recurring_transactions',
      where: conditions.isNotEmpty ? conditions.join(' AND ') : null,
      whereArgs: args.isNotEmpty ? args : null,
      orderBy: 'createdAt DESC',
    );

    return maps.map((map) => RecurringTransaction.fromMap(map)).toList();
  }

  Future<RecurringTransaction?> getRecurringTransactionById(String id) async {
    final db = await database;
    final maps = await db.query(
      'recurring_transactions',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return RecurringTransaction.fromMap(maps.first);
  }

  Future<int> updateRecurringTransaction(RecurringTransaction recurring) async {
    final db = await database;
    return await db.update(
      'recurring_transactions',
      recurring.toMap(),
      where: 'id = ?',
      whereArgs: [recurring.id],
    );
  }

  Future<int> deleteRecurringTransaction(String id) async {
    final db = await database;
    return await db.delete(
      'recurring_transactions',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<RecurringTransaction>> getDueRecurringTransactions() async {
    final db = await database;
    final now = DateTime.now();
    
    final maps = await db.query(
      'recurring_transactions',
      where: 'isEnabled = 1 AND (nextOccurrence IS NULL OR nextOccurrence <= ?)',
      whereArgs: [now.toIso8601String()],
    );

    return maps.map((map) => RecurringTransaction.fromMap(map)).toList();
  }

  Future<void> updateCategorySortOrder(List<Category> categories) async {
    final db = await database;
    final batch = db.batch();
    
    for (var i = 0; i < categories.length; i++) {
      batch.update(
        'categories',
        {'sortOrder': i},
        where: 'id = ?',
        whereArgs: [categories[i].id],
      );
    }
    
    await batch.commit(noResult: true);
  }
}
