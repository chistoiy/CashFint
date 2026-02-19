import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/utils.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../add_record/add_record_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchController = TextEditingController();
  List<TransactionRecord> _searchResults = [];
  bool _isSearching = false;
  List<String> _searchHistory = [];
  
  Set<String> _selectedIds = {};
  bool _isSelectMode = false;

  DateTime? _startDate;
  DateTime? _endDate;
  RecordType? _selectedType;
  String? _selectedCategoryId;
  String? _selectedTagId;
  String? _selectedAccountBookId;
  String? _selectedWalletId;
  bool _showFilters = false;

  @override
  void initState() {
    super.initState();
    _loadSearchHistory();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AccountBookProvider>().loadData();
      context.read<WalletProvider>().loadData();
    });
  }

  Future<void> _loadSearchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final history = prefs.getStringList('search_history') ?? [];
    setState(() {
      _searchHistory = history;
    });
  }

  Future<void> _saveSearchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('search_history', _searchHistory);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _isSelectMode
            ? Text('已选择 ${_selectedIds.length} 项')
            : TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: '搜索账单（金额、备注、标签）',
                  border: InputBorder.none,
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _searchResults = [];
                      });
                    },
                  ),
                ),
                onSubmitted: _search,
                autofocus: true,
              ),
        actions: [
          if (_isSelectMode) ...[
            IconButton(
              icon: const Icon(Icons.select_all),
              onPressed: _selectAll,
            ),
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: _selectedIds.isNotEmpty ? _batchDelete : null,
            ),
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: _exitSelectMode,
            ),
          ] else ...[
            IconButton(
              icon: Icon(_showFilters ? Icons.filter_list : Icons.filter_list_outlined),
              onPressed: () {
                setState(() {
                  _showFilters = !_showFilters;
                });
              },
            ),
            if (_searchResults.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.checklist),
                onPressed: _enterSelectMode,
              ),
          ],
        ],
      ),
      body: Column(
        children: [
          if (_showFilters && !_isSelectMode) _buildFilters(),
          Expanded(
            child: _buildBody(),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Consumer3<TransactionProvider, AccountBookProvider, WalletProvider>(
      builder: (context, provider, accountBookProvider, walletProvider, child) {
        return Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: NeuStyles.convex(radius: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _buildFilterChip(
                      label: _startDate != null
                          ? AppDateUtils.formatDateShort(_startDate!)
                          : '开始日期',
                      onTap: () => _selectStartDate(),
                      onClear: _startDate != null
                          ? () => setState(() => _startDate = null)
                          : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildFilterChip(
                      label: _endDate != null
                          ? AppDateUtils.formatDateShort(_endDate!)
                          : '结束日期',
                      onTap: () => _selectEndDate(),
                      onClear: _endDate != null
                          ? () => setState(() => _endDate = null)
                          : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: NeuStyles.concave(radius: 10),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isDense: true,
                          hint: const Text('账本'),
                          value: _selectedAccountBookId,
                          isExpanded: true,
                          items: [
                            const DropdownMenuItem(value: null, child: Text('全部账本')),
                            ...accountBookProvider.accountBooks.map((b) => DropdownMenuItem(
                              value: b.id,
                              child: Text(b.name),
                            )),
                          ],
                          onChanged: (value) {
                            setState(() => _selectedAccountBookId = value);
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: NeuStyles.concave(radius: 10),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isDense: true,
                          hint: const Text('钱包'),
                          value: _selectedWalletId,
                          isExpanded: true,
                          items: [
                            const DropdownMenuItem(value: null, child: Text('全部钱包')),
                            ...walletProvider.wallets.map((w) => DropdownMenuItem(
                              value: w.id,
                              child: Text(w.name),
                            )),
                          ],
                          onChanged: (value) {
                            setState(() => _selectedWalletId = value);
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildChoiceChip('全部', _selectedType == null, () => setState(() => _selectedType = null)),
                  _buildChoiceChip('收入', _selectedType == RecordType.income, () => setState(() => _selectedType = RecordType.income)),
                  _buildChoiceChip('支出', _selectedType == RecordType.expense, () => setState(() => _selectedType = RecordType.expense)),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: NeuStyles.concave(radius: 10),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isDense: true,
                    hint: const Text('分类'),
                    value: _selectedCategoryId,
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem(value: null, child: Text('全部分类')),
                      ...provider.categories.map((c) => DropdownMenuItem(
                        value: c.id,
                        child: Text(c.name),
                      )),
                    ],
                    onChanged: (value) {
                      setState(() => _selectedCategoryId = value);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _clearFilters,
                    child: const Text('清除筛选'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () => _search(_searchController.text),
                    child: const Text('搜索'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildChoiceChip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: selected
            ? NeuStyles.pressed(radius: 20)
            : NeuStyles.convex(radius: 20),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppColors.primary : AppColors.textSecondary,
            fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required VoidCallback onTap,
    VoidCallback? onClear,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: NeuStyles.convex(radius: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.calendar_today, size: 16),
            const SizedBox(width: 8),
            Text(label, style: AppTextStyles.caption),
            if (onClear != null) ...[
              const SizedBox(width: 4),
              GestureDetector(
                onTap: onClear,
                child: const Icon(Icons.close, size: 16),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isSearching) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_searchResults.isNotEmpty) {
      return _buildSearchResults();
    }

    if (_searchHistory.isNotEmpty) {
      return _buildSearchHistory();
    }

    return _buildEmptyState();
  }

  Widget _buildSearchResults() {
    return Consumer<TransactionProvider>(
      builder: (context, provider, child) {
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _searchResults.length,
          itemBuilder: (context, index) {
            final record = _searchResults[index];
            final category = provider.getCategoryById(record.categoryId);
            final isSelected = _selectedIds.contains(record.id);

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: isSelected
                  ? NeuStyles.pressed(radius: 14)
                  : NeuStyles.convex(radius: 14),
              child: ListTile(
                leading: _isSelectMode
                    ? Container(
                        width: 44,
                        height: 44,
                        decoration: NeuStyles.circle(),
                        child: Icon(
                          isSelected ? Icons.check_circle : Icons.circle_outlined,
                          color: isSelected ? AppColors.primary : AppColors.textHint,
                        ),
                      )
                    : Container(
                        width: 44,
                        height: 44,
                        decoration: NeuStyles.circle(),
                        child: Icon(
                          _getCategoryIcon(category?.iconName ?? 'more_horiz'),
                          color: category?.color ?? AppColors.primary,
                        ),
                      ),
                title: Text(category?.name ?? '未知分类'),
                subtitle: Text(
                  record.note ?? AppDateUtils.formatRelative(record.date),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Text(
                  '${record.type == RecordType.income ? '+' : '-'}¥${NumberUtils.formatCurrency(record.amount)}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: record.type == RecordType.income
                        ? AppColors.income
                        : AppColors.expense,
                  ),
                ),
                onTap: () {
                  if (_isSelectMode) {
                    _toggleSelection(record.id);
                  } else {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => AddRecordScreen(existingRecord: record),
                      ),
                    );
                  }
                },
                onLongPress: () {
                  if (!_isSelectMode) {
                    _enterSelectMode();
                    _toggleSelection(record.id);
                  }
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSearchHistory() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('搜索历史', style: AppTextStyles.subtitle),
              TextButton(
                onPressed: () async {
                  setState(() {
                    _searchHistory = [];
                  });
                  await _saveSearchHistory();
                },
                child: const Text('清除'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _searchHistory.map((keyword) {
              return GestureDetector(
                onTap: () {
                  _searchController.text = keyword;
                  _search(keyword);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: NeuStyles.convex(radius: 20),
                  child: Text(keyword),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: NeuStyles.circle(),
            child: Icon(Icons.search, size: 48, color: AppColors.textHint),
          ),
          const SizedBox(height: 16),
          const Text('搜索您的账单', style: AppTextStyles.bodySecondary),
          const SizedBox(height: 8),
          const Text('输入金额、备注或标签进行搜索', style: AppTextStyles.caption),
        ],
      ),
    );
  }

  IconData _getCategoryIcon(String iconName) {
    final iconMap = {
      'restaurant': Icons.restaurant,
      'directions_car': Icons.directions_car,
      'shopping_bag': Icons.shopping_bag,
      'home': Icons.home,
      'movie': Icons.movie,
      'more_horiz': Icons.more_horiz,
      'account_balance_wallet': Icons.account_balance_wallet,
      'work': Icons.work,
      'trending_up': Icons.trending_up,
      'card_giftcard': Icons.card_giftcard,
    };
    return iconMap[iconName] ?? Icons.more_horiz;
  }

  void _search(String query) async {
    if (query.isEmpty && _startDate == null && _selectedType == null && _selectedAccountBookId == null && _selectedWalletId == null) {
      setState(() {
        _searchResults = [];
      });
      return;
    }

    setState(() {
      _isSearching = true;
    });

    final provider = context.read<TransactionProvider>();
    var results = provider.transactions.where((t) {
      bool matches = true;

      if (query.isNotEmpty) {
        matches = matches &&
            (t.note?.toLowerCase().contains(query.toLowerCase()) ?? false ||
                t.amount.toString().contains(query) ||
                t.tagIds.any((tagId) {
                  final tag = provider.tags.firstWhere(
                    (t) => t.id == tagId,
                    orElse: () => Tag(id: '', name: '', createdAt: DateTime.now(), updatedAt: DateTime.now()),
                  );
                  return tag.name.toLowerCase().contains(query.toLowerCase());
                }));
      }

      if (_startDate != null) {
        matches = matches && t.date.isAfter(_startDate!);
      }

      if (_endDate != null) {
        matches = matches && t.date.isBefore(_endDate!.add(const Duration(days: 1)));
      }

      if (_selectedType != null) {
        matches = matches && t.type == _selectedType;
      }

      if (_selectedCategoryId != null) {
        matches = matches && t.categoryId == _selectedCategoryId;
      }

      if (_selectedAccountBookId != null) {
        matches = matches && t.accountBookId == _selectedAccountBookId;
      }

      if (_selectedWalletId != null) {
        matches = matches && t.walletId == _selectedWalletId;
      }

      return matches && !t.isDeleted;
    }).toList();

    if (query.isNotEmpty && !_searchHistory.contains(query)) {
      _searchHistory.insert(0, query);
      if (_searchHistory.length > 10) {
        _searchHistory.removeLast();
      }
      await _saveSearchHistory();
    }

    setState(() {
      _searchResults = results;
      _isSearching = false;
    });
  }

  void _clearFilters() {
    setState(() {
      _startDate = null;
      _endDate = null;
      _selectedType = null;
      _selectedCategoryId = null;
      _selectedTagId = null;
      _selectedAccountBookId = null;
      _selectedWalletId = null;
    });
  }

  Future<void> _selectStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked;
      });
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
      setState(() {
        _endDate = picked;
      });
    }
  }

  void _enterSelectMode() {
    setState(() {
      _isSelectMode = true;
      _selectedIds = {};
    });
  }

  void _exitSelectMode() {
    setState(() {
      _isSelectMode = false;
      _selectedIds = {};
    });
  }

  void _toggleSelection(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  void _selectAll() {
    setState(() {
      if (_selectedIds.length == _searchResults.length) {
        _selectedIds = {};
      } else {
        _selectedIds = _searchResults.map((r) => r.id).toSet();
      }
    });
  }

  void _batchDelete() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('批量删除'),
        content: Text('确定要删除选中的 ${_selectedIds.length} 条记录吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              final provider = context.read<TransactionProvider>();
              for (var id in _selectedIds) {
                await provider.deleteTransaction(id);
              }
              Navigator.pop(context);
              _exitSelectMode();
              _search(_searchController.text);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('已删除选中记录')),
                );
              }
            },
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }
}
