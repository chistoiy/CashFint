import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/utils.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';

enum TimeView { day, week, month, year, custom }

enum ChartType { pie, bar, line }

enum SortType { amountDesc, amountAsc, nameAsc }

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  TimeView _timeView = TimeView.month;
  DateTime _selectedDate = DateTime.now();
  DateTime _viewStartDate = DateTime.now();
  DateTime _viewEndDate = DateTime.now();
  RecordType _selectedType = RecordType.expense;
  String? _selectedAccountBookId;
  String? _selectedWalletId;
  String? _selectedParentCategoryId;
  String? _selectedSubCategoryId;
  List<String> _selectedTagIds = [];
  ChartType _chartType = ChartType.pie;
  SortType _sortType = SortType.amountDesc;
  bool _showSettings = false;

  DateTime? _customStartDate;
  DateTime? _customEndDate;

  List<String> _enabledStatItems = [
    'todayIncome',
    'todayExpense',
    'monthIncome',
    'monthExpense',
    'monthBalance',
    'totalAssets',
  ];

  int _selectedYear = DateTime.now().year;
  int _selectedMonth = DateTime.now().month;
  DateTime _selectedDay = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _updateDateRange();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AccountBookProvider>().loadData();
      context.read<WalletProvider>().loadData();
    });
  }

  void _updateDateRange() {
    final now = DateTime.now();
    switch (_timeView) {
      case TimeView.day:
        _viewStartDate = DateTime(
          _selectedDay.year,
          _selectedDay.month,
          _selectedDay.day,
        );
        _viewEndDate = _viewStartDate
            .add(const Duration(days: 1))
            .subtract(const Duration(seconds: 1));
        break;
      case TimeView.week:
        final weekday = _selectedDate.weekday;
        _viewStartDate = DateTime(
          _selectedDate.year,
          _selectedDate.month,
          _selectedDate.day,
        ).subtract(Duration(days: weekday - 1));
        _viewEndDate = _viewStartDate
            .add(const Duration(days: 7))
            .subtract(const Duration(seconds: 1));
        break;
      case TimeView.month:
        _viewStartDate = DateTime(_selectedYear, _selectedMonth, 1);
        _viewEndDate = DateTime(
          _selectedYear,
          _selectedMonth + 1,
          1,
        ).subtract(const Duration(seconds: 1));
        break;
      case TimeView.year:
        _viewStartDate = DateTime(_selectedYear, 1, 1);
        _viewEndDate = DateTime(_selectedYear, 12, 31, 23, 59, 59);
        break;
      case TimeView.custom:
        if (_customStartDate != null && _customEndDate != null) {
          _viewStartDate = DateTime(
            _customStartDate!.year,
            _customStartDate!.month,
            _customStartDate!.day,
          );
          _viewEndDate = DateTime(
            _customEndDate!.year,
            _customEndDate!.month,
            _customEndDate!.day,
            23,
            59,
            59,
          );
        }
        break;
    }
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final items =
        prefs.getStringList('enabled_stat_items') ??
        [
          'todayIncome',
          'todayExpense',
          'monthIncome',
          'monthExpense',
          'monthBalance',
          'totalAssets',
        ];
    setState(() {
      _enabledStatItems = items;
    });
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('enabled_stat_items', _enabledStatItems);
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('统计分析'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => setState(() => _showSettings = !_showSettings),
          ),
          IconButton(
            icon: const Icon(Icons.file_download_outlined),
            onPressed: _exportReport,
          ),
        ],
      ),
      body: Consumer3<TransactionProvider, AccountBookProvider, WalletProvider>(
        builder:
            (context, provider, accountBookProvider, walletProvider, child) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTimeViewSelector(),
                    const SizedBox(height: 12),
                    _buildTimeNavigation(),
                    const SizedBox(height: 12),
                    _buildDimensionSelector(
                      provider,
                      accountBookProvider,
                      walletProvider,
                    ),
                    if (_showSettings) ...[
                      const SizedBox(height: 12),
                      _buildSettingsPanel(),
                    ],
                    const SizedBox(height: 20),
                    if (_timeView == TimeView.year)
                      _buildYearView(provider)
                    else if (_timeView == TimeView.day)
                      _buildDayView(provider)
                    else
                      _buildDefaultView(provider, walletProvider),
                  ],
                ),
              );
            },
      ),
    );
  }

  Widget _buildTimeViewSelector() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: TimeView.values.map((view) {
          final isSelected = _timeView == view;
          String label;
          switch (view) {
            case TimeView.day:
              label = '日';
              break;
            case TimeView.week:
              label = '周';
              break;
            case TimeView.month:
              label = '月';
              break;
            case TimeView.year:
              label = '年';
              break;
            case TimeView.custom:
              label = '自定义';
              break;
          }
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _timeView = view;
                  if (view == TimeView.custom) {
                    _showCustomDateRangePicker();
                  } else {
                    _updateDateRange();
                  }
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                decoration: isSelected
                    ? NeuStyles.pressed(radius: 20)
                    : NeuStyles.convex(radius: 20),
                child: Text(
                  label,
                  style: TextStyle(
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.textSecondary,
                    fontWeight: isSelected
                        ? FontWeight.w600
                        : FontWeight.normal,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTimeNavigation() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: NeuStyles.convex(radius: 12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: _navigatePrevious,
              ),
              GestureDetector(
                onTap: _showDatePicker,
                child: _buildTimeLabelWidget(),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: _navigateNext,
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildQuickTimeSelector(),
        ],
      ),
    );
  }

  Widget _buildTimeLabelWidget() {
    if (_timeView == TimeView.month) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: _showYearPicker,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: NeuStyles.convex(radius: 8),
              child: Text('${_selectedYear}年', style: AppTextStyles.subtitle),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _showMonthGridPicker,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: NeuStyles.convex(radius: 8),
              child: Text('$_selectedMonth月', style: AppTextStyles.subtitle),
            ),
          ),
        ],
      );
    }
    return Text(_getTimeLabel(), style: AppTextStyles.subtitle);
  }

  void _showMonthGridPicker() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('选择月份'),
        content: SizedBox(
          width: 280,
          height: 200,
          child: GridView.count(
            crossAxisCount: 4,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            children: List.generate(12, (index) {
              final month = index + 1;
              final isSelected = month == _selectedMonth;
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedMonth = month;
                    _updateDateRange();
                  });
                  Navigator.pop(context);
                },
                child: Container(
                  decoration: isSelected
                      ? NeuStyles.pressed(radius: 12)
                      : NeuStyles.convex(radius: 12),
                  child: Center(
                    child: Text(
                      '$month月',
                      style: TextStyle(
                        fontSize: 14,
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.textPrimary,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickTimeSelector() {
    switch (_timeView) {
      case TimeView.day:
        return _buildDayQuickSelector();
      case TimeView.week:
        return const SizedBox.shrink();
      case TimeView.month:
        return const SizedBox.shrink();
      case TimeView.year:
        return const SizedBox.shrink();
      case TimeView.custom:
        return const SizedBox.shrink();
    }
  }

  Widget _buildDayQuickSelector() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildQuickChip('今天', () {
            setState(() {
              _selectedDay = DateTime.now();
              _updateDateRange();
            });
          }),
          const SizedBox(width: 8),
          _buildQuickChip('昨天', () {
            setState(() {
              _selectedDay = DateTime.now().subtract(const Duration(days: 1));
              _updateDateRange();
            });
          }),
          const SizedBox(width: 8),
          _buildQuickChip('前天', () {
            setState(() {
              _selectedDay = DateTime.now().subtract(const Duration(days: 2));
              _updateDateRange();
            });
          }),
        ],
      ),
    );
  }

  Widget _buildQuickChip(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: NeuStyles.convex(radius: 12),
        child: Text(label, style: const TextStyle(fontSize: 11)),
      ),
    );
  }

  String _getTimeLabel() {
    switch (_timeView) {
      case TimeView.day:
        return '${_selectedDay.year}年${_selectedDay.month}月${_selectedDay.day}日';
      case TimeView.week:
        final start = _viewStartDate;
        final end = _viewEndDate;
        final weekNum = _getWeekNumber(_selectedDate);
        return '${_selectedDate.year}年 第$weekNum周 (${start.month}/${start.day}-${end.month}/${end.day})';
      case TimeView.month:
        return '${_selectedYear}年${_selectedMonth}月';
      case TimeView.year:
        return '${_selectedYear}年';
      case TimeView.custom:
        if (_customStartDate != null && _customEndDate != null) {
          return '${_customStartDate!.year}/${_customStartDate!.month}/${_customStartDate!.day} - ${_customEndDate!.year}/${_customEndDate!.month}/${_customEndDate!.day}';
        }
        return '选择时间范围';
    }
  }

  void _showCustomDateRangePicker() {
    DateTime tempStartDate =
        _customStartDate ?? DateTime.now().subtract(const Duration(days: 30));
    DateTime tempEndDate = _customEndDate ?? DateTime.now();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.background,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text('选择时间范围'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: NeuStyles.concave(radius: 12),
                    child: Column(
                      children: [
                        const Text('开始日期', style: AppTextStyles.caption),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildScrollPicker(
                              value: tempStartDate.year,
                              minValue: 2000,
                              maxValue: DateTime.now().year,
                              onChanged: (value) {
                                setDialogState(() {
                                  tempStartDate = DateTime(
                                    value,
                                    tempStartDate.month,
                                    tempStartDate.day,
                                  );
                                });
                              },
                              suffix: '年',
                            ),
                            const SizedBox(width: 4),
                            _buildScrollPicker(
                              value: tempStartDate.month,
                              minValue: 1,
                              maxValue: 12,
                              onChanged: (value) {
                                setDialogState(() {
                                  tempStartDate = DateTime(
                                    tempStartDate.year,
                                    value,
                                    tempStartDate.day,
                                  );
                                });
                              },
                              suffix: '月',
                            ),
                            const SizedBox(width: 4),
                            _buildScrollPicker(
                              value: tempStartDate.day,
                              minValue: 1,
                              maxValue: DateTime(
                                tempStartDate.year,
                                tempStartDate.month + 1,
                                0,
                              ).day,
                              onChanged: (value) {
                                setDialogState(() {
                                  tempStartDate = DateTime(
                                    tempStartDate.year,
                                    tempStartDate.month,
                                    value,
                                  );
                                });
                              },
                              suffix: '日',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: NeuStyles.concave(radius: 12),
                    child: Column(
                      children: [
                        const Text('结束日期', style: AppTextStyles.caption),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildScrollPicker(
                              value: tempEndDate.year,
                              minValue: 2000,
                              maxValue: DateTime.now().year,
                              onChanged: (value) {
                                setDialogState(() {
                                  tempEndDate = DateTime(
                                    value,
                                    tempEndDate.month,
                                    tempEndDate.day,
                                  );
                                });
                              },
                              suffix: '年',
                            ),
                            const SizedBox(width: 4),
                            _buildScrollPicker(
                              value: tempEndDate.month,
                              minValue: 1,
                              maxValue: 12,
                              onChanged: (value) {
                                setDialogState(() {
                                  tempEndDate = DateTime(
                                    tempEndDate.year,
                                    value,
                                    tempEndDate.day,
                                  );
                                });
                              },
                              suffix: '月',
                            ),
                            const SizedBox(width: 4),
                            _buildScrollPicker(
                              value: tempEndDate.day,
                              minValue: 1,
                              maxValue: DateTime(
                                tempEndDate.year,
                                tempEndDate.month + 1,
                                0,
                              ).day,
                              onChanged: (value) {
                                setDialogState(() {
                                  tempEndDate = DateTime(
                                    tempEndDate.year,
                                    tempEndDate.month,
                                    value,
                                  );
                                });
                              },
                              suffix: '日',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('取消'),
              ),
              ElevatedButton(
                onPressed: () {
                  if (tempStartDate.isAfter(tempEndDate)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('开始日期不能晚于结束日期')),
                    );
                    return;
                  }
                  setState(() {
                    _customStartDate = tempStartDate;
                    _customEndDate = tempEndDate;
                    _updateDateRange();
                  });
                  Navigator.pop(context);
                },
                child: const Text('确定'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildScrollPicker({
    required int value,
    required int minValue,
    required int maxValue,
    required Function(int) onChanged,
    required String suffix,
  }) {
    return Container(
      constraints: const BoxConstraints(minWidth: 60, maxWidth: 80),
      height: 36,
      decoration: NeuStyles.convex(radius: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 28,
            child: IconButton(
              icon: const Icon(Icons.remove, size: 14),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
              onPressed: value > minValue ? () => onChanged(value - 1) : null,
            ),
          ),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('$value$suffix', style: AppTextStyles.body),
            ),
          ),
          SizedBox(
            width: 28,
            child: IconButton(
              icon: const Icon(Icons.add, size: 14),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
              onPressed: value < maxValue ? () => onChanged(value + 1) : null,
            ),
          ),
        ],
      ),
    );
  }

  int _getWeekNumber(DateTime date) {
    final firstDayOfYear = DateTime(date.year, 1, 1);
    final days = date.difference(firstDayOfYear).inDays;
    return ((days + firstDayOfYear.weekday) / 7).ceil();
  }

  void _navigatePrevious() {
    setState(() {
      switch (_timeView) {
        case TimeView.day:
          _selectedDay = _selectedDay.subtract(const Duration(days: 1));
          break;
        case TimeView.week:
          _selectedDate = _selectedDate.subtract(const Duration(days: 7));
          break;
        case TimeView.month:
          if (_selectedMonth == 1) {
            _selectedMonth = 12;
            _selectedYear--;
          } else {
            _selectedMonth--;
          }
          break;
        case TimeView.year:
          _selectedYear--;
          break;
        case TimeView.custom:
          return;
      }
      _updateDateRange();
    });
  }

  void _navigateNext() {
    setState(() {
      switch (_timeView) {
        case TimeView.day:
          _selectedDay = _selectedDay.add(const Duration(days: 1));
          break;
        case TimeView.week:
          _selectedDate = _selectedDate.add(const Duration(days: 7));
          break;
        case TimeView.month:
          if (_selectedMonth == 12) {
            _selectedMonth = 1;
            _selectedYear++;
          } else {
            _selectedMonth++;
          }
          break;
        case TimeView.year:
          _selectedYear++;
          break;
        case TimeView.custom:
          return;
      }
      _updateDateRange();
    });
  }

  void _showDatePicker() {
    switch (_timeView) {
      case TimeView.year:
        _showYearPicker();
        break;
      case TimeView.month:
        _showMonthPicker();
        break;
      case TimeView.week:
        _showWeekPicker();
        break;
      case TimeView.day:
        _showDayPicker();
        break;
      case TimeView.custom:
        _showCustomDateRangePicker();
        break;
    }
  }

  void _showYearPicker() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('选择年份'),
        content: SizedBox(
          width: 300,
          height: 300,
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemCount: 20,
            itemBuilder: (context, index) {
              final year = DateTime.now().year - index;
              final isSelected = year == _selectedYear;
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedYear = year;
                    _updateDateRange();
                  });
                  Navigator.pop(context);
                },
                child: Container(
                  decoration: isSelected
                      ? NeuStyles.pressed(radius: 12)
                      : NeuStyles.convex(radius: 12),
                  child: Center(
                    child: Text(
                      '$year',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _showMonthPicker() {
    int tempYear = _selectedYear;
    int tempMonth = _selectedMonth;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.background,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('选择年月'),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _selectedYear = DateTime.now().year;
                      _selectedMonth = DateTime.now().month;
                      _updateDateRange();
                    });
                    Navigator.pop(context);
                  },
                  child: const Text('今天'),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: NeuStyles.concave(radius: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left),
                        onPressed: () {
                          setDialogState(() {
                            tempYear--;
                          });
                        },
                      ),
                      GestureDetector(
                        onTap: () => _showYearGridPicker(context, (year) {
                          setDialogState(() {
                            tempYear = year;
                          });
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: NeuStyles.convex(radius: 8),
                          child: Text(
                            '$tempYear年',
                            style: AppTextStyles.subtitle,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right),
                        onPressed: () {
                          setDialogState(() {
                            tempYear++;
                          });
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text('选择月份', style: AppTextStyles.caption),
                const SizedBox(height: 8),
                GridView.count(
                  shrinkWrap: true,
                  crossAxisCount: 4,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  children: List.generate(12, (index) {
                    final month = index + 1;
                    final isSelected =
                        month == tempMonth && tempYear == _selectedYear;
                    return GestureDetector(
                      onTap: () {
                        setDialogState(() {
                          tempMonth = month;
                        });
                        setState(() {
                          _selectedYear = tempYear;
                          _selectedMonth = month;
                          _updateDateRange();
                        });
                        Navigator.pop(context);
                      },
                      child: Container(
                        decoration: isSelected
                            ? NeuStyles.pressed(radius: 12)
                            : NeuStyles.convex(radius: 12),
                        child: Center(
                          child: Text(
                            '$month月',
                            style: TextStyle(
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.textPrimary,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showYearGridPicker(BuildContext context, Function(int) onYearSelected) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('选择年份'),
        content: SizedBox(
          width: 280,
          height: 280,
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemCount: 20,
            itemBuilder: (context, index) {
              final year = DateTime.now().year - index;
              return GestureDetector(
                onTap: () {
                  onYearSelected(year);
                  Navigator.pop(context);
                },
                child: Container(
                  decoration: NeuStyles.convex(radius: 12),
                  child: Center(
                    child: Text('$year', style: const TextStyle(fontSize: 14)),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _showWeekPicker() {
    final currentYear = _selectedDate.year;
    final weeksInYear = _getWeeksInYear(currentYear);

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.background,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('选择周'),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _selectedDate = DateTime.now();
                      _updateDateRange();
                    });
                    Navigator.pop(context);
                  },
                  child: const Text('本周'),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left),
                      onPressed: () {
                        setDialogState(() {
                          _selectedYear--;
                        });
                      },
                    ),
                    Text('$_selectedYear年', style: AppTextStyles.subtitle),
                    IconButton(
                      icon: const Icon(Icons.chevron_right),
                      onPressed: () {
                        setDialogState(() {
                          _selectedYear++;
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: 300,
                  height: 300,
                  child: GridView.builder(
                    shrinkWrap: true,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                    itemCount: weeksInYear,
                    itemBuilder: (context, index) {
                      final week = index + 1;
                      final isSelected =
                          week == _getWeekNumber(_selectedDate) &&
                          _selectedDate.year == _selectedYear;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedDate = _getDateFromWeek(
                              _selectedYear,
                              week,
                            );
                            _updateDateRange();
                          });
                          Navigator.pop(context);
                        },
                        child: Container(
                          decoration: isSelected
                              ? NeuStyles.pressed(radius: 12)
                              : NeuStyles.convex(radius: 12),
                          child: Center(
                            child: Text(
                              '第$week周',
                              style: TextStyle(
                                fontSize: 12,
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.textPrimary,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  int _getWeeksInYear(int year) {
    final lastDay = DateTime(year, 12, 31);
    return _getWeekNumber(lastDay);
  }

  DateTime _getDateFromWeek(int year, int week) {
    final firstDay = DateTime(year, 1, 1);
    final days = (week - 1) * 7 - firstDay.weekday + 1;
    return firstDay.add(Duration(days: days));
  }

  void _showDayPicker() {
    showDatePicker(
      context: context,
      initialDate: _selectedDay,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    ).then((date) {
      if (date != null) {
        setState(() {
          _selectedDay = date;
          _updateDateRange();
        });
      }
    });
  }

  Widget _buildDimensionSelector(
    TransactionProvider provider,
    AccountBookProvider accountBookProvider,
    WalletProvider walletProvider,
  ) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: NeuStyles.concave(radius: 12),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isDense: true,
                    hint: const Text('大类'),
                    value: _selectedParentCategoryId,
                    items: [
                      const DropdownMenuItem(value: null, child: Text('全部分类')),
                      ...provider.categories
                          .where((c) => c.parentId == null && !c.isHidden)
                          .map(
                            (c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(c.name),
                            ),
                          ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _selectedParentCategoryId = value;
                        _selectedSubCategoryId = null;
                      });
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: NeuStyles.concave(radius: 12),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isDense: true,
                    hint: const Text('小类'),
                    value: _selectedSubCategoryId,
                    items: [
                      const DropdownMenuItem(value: null, child: Text('全部小类')),
                      ...provider.categories
                          .where(
                            (c) =>
                                c.parentId == _selectedParentCategoryId &&
                                !c.isHidden,
                          )
                          .map(
                            (c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(c.name),
                            ),
                          ),
                    ],
                    onChanged: (value) {
                      setState(() => _selectedSubCategoryId = value);
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: NeuStyles.concave(radius: 12),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isDense: true,
                    hint: const Text('钱包'),
                    value: _selectedWalletId,
                    items: [
                      const DropdownMenuItem(value: null, child: Text('全部钱包')),
                      ...walletProvider.wallets.map(
                        (w) =>
                            DropdownMenuItem(value: w.id, child: Text(w.name)),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() => _selectedWalletId = value);
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GestureDetector(
                onTap: _showTagSelector,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
                  decoration: NeuStyles.concave(radius: 12),
                  child: Row(
                    children: [
                      Icon(
                        Icons.label_outline,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _selectedTagIds.isEmpty
                              ? '标签'
                              : '${_selectedTagIds.length}个标签',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _showTagSelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Consumer<TransactionProvider>(
        builder: (context, provider, child) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('选择标签', style: AppTextStyles.subtitle),
                      TextButton(
                        onPressed: () {
                          setState(() => _selectedTagIds = []);
                          Navigator.pop(context);
                        },
                        child: const Text('清除'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: provider.tags.map((tag) {
                      final isSelected = _selectedTagIds.contains(tag.id);
                      return FilterChip(
                        label: Text(tag.name),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _selectedTagIds.add(tag.id);
                            } else {
                              _selectedTagIds.remove(tag.id);
                            }
                          });
                        },
                        selectedColor: AppColors.primary.withValues(alpha: 0.2),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Center(child: Text('确定')),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSettingsPanel() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: NeuStyles.convex(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('自定义统计项', style: AppTextStyles.subtitle),
              GestureDetector(
                onTap: () {
                  setState(() {
                    _enabledStatItems = [
                      'todayIncome',
                      'todayExpense',
                      'monthIncome',
                      'monthExpense',
                      'monthBalance',
                      'totalAssets',
                    ];
                  });
                  _saveSettings();
                },
                child: Text(
                  '重置',
                  style: TextStyle(color: AppColors.primary, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildStatItemToggle('今日收入', 'todayIncome'),
              _buildStatItemToggle('今日支出', 'todayExpense'),
              _buildStatItemToggle('本月收入', 'monthIncome'),
              _buildStatItemToggle('本月支出', 'monthExpense'),
              _buildStatItemToggle('本月结余', 'monthBalance'),
              _buildStatItemToggle('总资产', 'totalAssets'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItemToggle(String label, String key) {
    final isEnabled = _enabledStatItems.contains(key);
    return FilterChip(
      label: Text(label, style: TextStyle(fontSize: 12)),
      selected: isEnabled,
      onSelected: (selected) {
        setState(() {
          if (selected) {
            _enabledStatItems.add(key);
          } else {
            _enabledStatItems.remove(key);
          }
        });
        _saveSettings();
      },
      selectedColor: AppColors.primary.withValues(alpha: 0.2),
    );
  }

  Widget _buildYearView(TransactionProvider provider) {
    final monthlyData = _getMonthlyData(provider);

    return Column(
      children: [
        _buildYearSummary(provider),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: NeuStyles.convex(radius: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('年度收支趋势', style: AppTextStyles.subtitle),
              const SizedBox(height: 16),
              SizedBox(
                height: 200,
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    maxY: _getMaxMonthlyValue(monthlyData) * 1.2,
                    barTouchData: BarTouchData(
                      enabled: true,
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (_) => AppColors.background,
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          final month = group.x + 1;
                          final data = monthlyData[group.x];
                          return BarTooltipItem(
                            '${month}月\n支出: ¥${NumberUtils.formatCurrency(data['expense'] as double)}\n收入: ¥${NumberUtils.formatCurrency(data['income'] as double)}',
                            const TextStyle(
                              fontSize: 10,
                              color: AppColors.textPrimary,
                            ),
                          );
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      show: true,
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            return Text(
                              '${value.toInt() + 1}月',
                              style: const TextStyle(fontSize: 10),
                            );
                          },
                          reservedSize: 30,
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      topTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    gridData: FlGridData(show: false),
                    barGroups: monthlyData.asMap().entries.map((entry) {
                      return BarChartGroupData(
                        x: entry.key,
                        barRods: [
                          BarChartRodData(
                            toY: entry.value['expense'] as double,
                            color: AppColors.expense.withValues(alpha: 0.8),
                            width: 12,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                          BarChartRodData(
                            toY: entry.value['income'] as double,
                            color: AppColors.income.withValues(alpha: 0.8),
                            width: 12,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _buildCategoryBreakdown(provider),
      ],
    );
  }

  Widget _buildYearSummary(TransactionProvider provider) {
    final transactions = _getFilteredTransactions(provider);
    final totalIncome = transactions
        .where((t) => t.type == RecordType.income)
        .fold(0.0, (sum, t) => sum + t.amount);
    final totalExpense = transactions
        .where((t) => t.type == RecordType.expense)
        .fold(0.0, (sum, t) => sum + t.amount);
    final balance = totalIncome - totalExpense;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: NeuStyles.convex(radius: 20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildSummaryItem('年收入', totalIncome, AppColors.income),
              Container(height: 40, width: 1, color: AppColors.divider),
              _buildSummaryItem('年支出', totalExpense, AppColors.expense),
              Container(height: 40, width: 1, color: AppColors.divider),
              _buildSummaryItem(
                '年结余',
                balance,
                balance >= 0 ? AppColors.income : AppColors.expense,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, double amount, Color color) {
    return Column(
      children: [
        Text(label, style: AppTextStyles.caption),
        const SizedBox(height: 4),
        Text(
          '¥${NumberUtils.formatCurrency(amount)}',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  List<Map<String, dynamic>> _getMonthlyData(TransactionProvider provider) {
    final result = <Map<String, dynamic>>[];

    for (int month = 1; month <= 12; month++) {
      final startOfMonth = DateTime(_selectedYear, month, 1);
      final endOfMonth = DateTime(
        _selectedYear,
        month + 1,
        1,
      ).subtract(const Duration(seconds: 1));

      final monthTransactions = _getFilteredTransactions(provider)
          .where(
            (t) => t.date.isAfter(startOfMonth) && t.date.isBefore(endOfMonth),
          )
          .toList();

      final income = monthTransactions
          .where((t) => t.type == RecordType.income)
          .fold(0.0, (sum, t) => sum + t.amount);
      final expense = monthTransactions
          .where((t) => t.type == RecordType.expense)
          .fold(0.0, (sum, t) => sum + t.amount);

      result.add({
        'month': month,
        'income': income,
        'expense': expense,
        'balance': income - expense,
      });
    }

    return result;
  }

  double _getMaxMonthlyValue(List<Map<String, dynamic>> data) {
    double maxVal = 0;
    for (var item in data) {
      if ((item['income'] as double) > maxVal)
        maxVal = item['income'] as double;
      if ((item['expense'] as double) > maxVal)
        maxVal = item['expense'] as double;
    }
    return maxVal;
  }

  void _showMonthDetail(TransactionProvider provider, int month) {
    setState(() {
      _timeView = TimeView.month;
      _selectedMonth = month;
      _updateDateRange();
    });
  }

  Widget _buildDayView(TransactionProvider provider) {
    return Column(
      children: [
        _buildDaySummary(provider),
        const SizedBox(height: 20),
        _buildDayCalendar(provider),
        const SizedBox(height: 20),
        _buildDayTransactions(provider),
      ],
    );
  }

  Widget _buildDaySummary(TransactionProvider provider) {
    final transactions = _getFilteredTransactions(provider)
        .where(
          (t) =>
              t.date.year == _selectedDay.year &&
              t.date.month == _selectedDay.month &&
              t.date.day == _selectedDay.day,
        )
        .toList();

    final income = transactions
        .where((t) => t.type == RecordType.income)
        .fold(0.0, (sum, t) => sum + t.amount);
    final expense = transactions
        .where((t) => t.type == RecordType.expense)
        .fold(0.0, (sum, t) => sum + t.amount);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: NeuStyles.convex(radius: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildSummaryItem('收入', income, AppColors.income),
          _buildSummaryItem('支出', expense, AppColors.expense),
          _buildSummaryItem(
            '结余',
            income - expense,
            income >= expense ? AppColors.income : AppColors.expense,
          ),
        ],
      ),
    );
  }

  Widget _buildDayCalendar(TransactionProvider provider) {
    final firstDay = DateTime(_selectedDay.year, _selectedDay.month, 1);
    final lastDay = DateTime(_selectedDay.year, _selectedDay.month + 1, 0);
    final startWeekday = firstDay.weekday;

    final days = <Widget>[];

    for (int i = 1; i < startWeekday; i++) {
      days.add(const SizedBox());
    }

    for (int day = 1; day <= lastDay.day; day++) {
      final date = DateTime(_selectedDay.year, _selectedDay.month, day);
      final isSelected = day == _selectedDay.day;
      final hasTransaction = _hasTransactionOnDay(provider, date);

      days.add(
        GestureDetector(
          onTap: () {
            setState(() {
              _selectedDay = date;
              _updateDateRange();
            });
          },
          child: Container(
            decoration: isSelected
                ? NeuStyles.pressed(radius: 16)
                : NeuStyles.convex(radius: 16),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$day',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textPrimary,
                    ),
                  ),
                  if (hasTransaction)
                    Container(
                      width: 4,
                      height: 4,
                      margin: const EdgeInsets.only(top: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: NeuStyles.convex(radius: 20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: () {
                  setState(() {
                    _selectedDay = DateTime(
                      _selectedDay.year,
                      _selectedDay.month - 1,
                      _selectedDay.day,
                    );
                    _updateDateRange();
                  });
                },
              ),
              Text(
                '${_selectedDay.year}年${_selectedDay.month}月',
                style: AppTextStyles.subtitle,
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: () {
                  setState(() {
                    _selectedDay = DateTime(
                      _selectedDay.year,
                      _selectedDay.month + 1,
                      _selectedDay.day,
                    );
                    _updateDateRange();
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 7,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
            children: [
              ...['一', '二', '三', '四', '五', '六', '日'].map(
                (d) => Center(child: Text(d, style: AppTextStyles.caption)),
              ),
              ...days,
            ],
          ),
        ],
      ),
    );
  }

  bool _hasTransactionOnDay(TransactionProvider provider, DateTime date) {
    return _getFilteredTransactions(provider).any(
      (t) =>
          t.date.year == date.year &&
          t.date.month == date.month &&
          t.date.day == date.day,
    );
  }

  Widget _buildDayTransactions(TransactionProvider provider) {
    final transactions =
        _getFilteredTransactions(provider)
            .where(
              (t) =>
                  t.date.year == _selectedDay.year &&
                  t.date.month == _selectedDay.month &&
                  t.date.day == _selectedDay.day,
            )
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));

    if (transactions.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: NeuStyles.convex(radius: 20),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.inbox_outlined, size: 48, color: AppColors.textHint),
              const SizedBox(height: 12),
              Text('当日无记账记录', style: AppTextStyles.bodySecondary),
            ],
          ),
        ),
      );
    }

    return Container(
      decoration: NeuStyles.convex(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text('记账明细', style: AppTextStyles.subtitle),
          ),
          ...transactions.map((t) => _buildTransactionItem(provider, t)),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildTransactionItem(
    TransactionProvider provider,
    TransactionRecord record,
  ) {
    final category = provider.getCategoryById(record.categoryId);
    final parentCategory = category?.parentId != null
        ? provider.categories.firstWhere(
            (c) => c.id == category!.parentId,
            orElse: () => category!,
          )
        : null;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: NeuStyles.concave(radius: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: NeuStyles.circle(),
            child: Icon(
              _getCategoryIcon(category?.iconName),
              color: category?.color ?? AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  parentCategory != null
                      ? '${parentCategory.name} - ${category?.name ?? "未知"}'
                      : category?.name ?? '未知',
                  style: AppTextStyles.body,
                ),
                if (record.note != null && record.note!.isNotEmpty)
                  Text(record.note!, style: AppTextStyles.caption),
              ],
            ),
          ),
          Text(
            '${record.type == RecordType.expense ? "-" : "+"}¥${NumberUtils.formatCurrency(record.amount)}',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: record.type == RecordType.expense
                  ? AppColors.expense
                  : AppColors.income,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDefaultView(
    TransactionProvider provider,
    WalletProvider walletProvider,
  ) {
    return Column(
      children: [
        _buildOverviewCards(provider, walletProvider),
        const SizedBox(height: 20),
        _buildCategoryCards(provider),
        const SizedBox(height: 20),
        _buildChartSection(provider),
        const SizedBox(height: 20),
        _buildCategoryList(provider),
      ],
    );
  }

  Widget _buildOverviewCards(
    TransactionProvider provider,
    WalletProvider walletProvider,
  ) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = todayStart.add(const Duration(days: 1));

    final todayTransactions = _getFilteredTransactions(provider)
        .where((t) => t.date.isAfter(todayStart) && t.date.isBefore(todayEnd))
        .toList();

    final periodTransactions = _getFilteredTransactions(provider);

    final todayIncome = todayTransactions
        .where((t) => t.type == RecordType.income)
        .fold(0.0, (sum, t) => sum + t.amount);
    final todayExpense = todayTransactions
        .where((t) => t.type == RecordType.expense)
        .fold(0.0, (sum, t) => sum + t.amount);
    final periodIncome = periodTransactions
        .where((t) => t.type == RecordType.income)
        .fold(0.0, (sum, t) => sum + t.amount);
    final periodExpense = periodTransactions
        .where((t) => t.type == RecordType.expense)
        .fold(0.0, (sum, t) => sum + t.amount);
    final periodBalance = periodIncome - periodExpense;
    final totalAssets = walletProvider.totalBalance;

    String periodLabel;
    switch (_timeView) {
      case TimeView.day:
        periodLabel = '当日';
        break;
      case TimeView.week:
        periodLabel = '本周';
        break;
      case TimeView.month:
        periodLabel = '本月';
        break;
      case TimeView.year:
        periodLabel = '本年';
        break;
      case TimeView.custom:
        periodLabel = '区间';
        break;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: NeuStyles.convex(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('财务概览', style: AppTextStyles.subtitle),
              Text(_getTimeLabel(), style: AppTextStyles.caption),
            ],
          ),
          const SizedBox(height: 16),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.5,
            children: [
              if (_enabledStatItems.contains('todayIncome'))
                _buildStatCard(
                  '今日收入',
                  todayIncome,
                  AppColors.income,
                  Icons.arrow_upward,
                ),
              if (_enabledStatItems.contains('todayExpense'))
                _buildStatCard(
                  '今日支出',
                  todayExpense,
                  AppColors.expense,
                  Icons.arrow_downward,
                ),
              if (_enabledStatItems.contains('monthIncome'))
                _buildStatCard(
                  '${periodLabel}收入',
                  periodIncome,
                  AppColors.income,
                  Icons.trending_up,
                ),
              if (_enabledStatItems.contains('monthExpense'))
                _buildStatCard(
                  '${periodLabel}支出',
                  periodExpense,
                  AppColors.expense,
                  Icons.trending_down,
                ),
              if (_enabledStatItems.contains('monthBalance'))
                _buildStatCard(
                  '${periodLabel}结余',
                  periodBalance,
                  periodBalance >= 0 ? AppColors.income : AppColors.expense,
                  Icons.account_balance_wallet,
                ),
              if (_enabledStatItems.contains('totalAssets'))
                _buildStatCard(
                  '总资产',
                  totalAssets,
                  AppColors.info,
                  Icons.savings,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    double amount,
    Color color,
    IconData icon,
  ) {
    return GestureDetector(
      onLongPress: () => _showStatExplanation(title),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: NeuStyles.concave(radius: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: NeuStyles.circle(),
                  child: Icon(icon, size: 14, color: color),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: AppTextStyles.caption,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '¥${NumberUtils.formatCurrency(amount)}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showStatExplanation(String title) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('$title 说明'),
        content: Text(_getStatExplanation(title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }

  String _getStatExplanation(String title) {
    switch (title) {
      case '今日收入':
        return '今日0:00至24:00的所有收入记录总和';
      case '今日支出':
        return '今日0:00至24:00的所有支出记录总和';
      case '本月收入':
        return '本月1日至本月最后一天的所有收入记录总和';
      case '本月支出':
        return '本月1日至本月最后一天的所有支出记录总和';
      case '本月结余':
        return '本月收入减去本月支出的差额';
      case '总资产':
        return '所有钱包余额的总和';
      default:
        return '';
    }
  }

  Widget _buildCategoryCards(TransactionProvider provider) {
    final expenseData = _getTopCategories(provider, RecordType.expense, 3);
    final incomeData = _getTopCategories(provider, RecordType.income, 3);

    return Row(
      children: [
        Expanded(
          child: _buildTopCategoryCard(
            '支出Top3',
            expenseData,
            AppColors.expense,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildTopCategoryCard('收入Top3', incomeData, AppColors.income),
        ),
      ],
    );
  }

  Widget _buildTopCategoryCard(
    String title,
    List<Map<String, dynamic>> data,
    Color baseColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: NeuStyles.convex(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTextStyles.caption),
          const SizedBox(height: 12),
          if (data.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text('暂无数据', style: AppTextStyles.caption),
              ),
            )
          else
            ...data.asMap().entries.map((entry) {
              final index = entry.key;
              final item = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: NeuStyles.circle(),
                      child: Center(
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: baseColor,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item['name'],
                            style: const TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: item['percentage'] / 100,
                              backgroundColor: AppColors.divider,
                              valueColor: AlwaysStoppedAnimation(
                                baseColor.withValues(alpha: 0.7),
                              ),
                              minHeight: 4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '¥${NumberUtils.formatCurrency(item['amount'])}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _getTopCategories(
    TransactionProvider provider,
    RecordType type,
    int limit,
  ) {
    final transactions = _getFilteredTransactions(
      provider,
    ).where((t) => t.type == type).toList();

    final categoryTotals = <String, double>{};
    for (var t in transactions) {
      final cat = provider.getCategoryById(t.categoryId);
      final parentId = cat?.parentId;
      final displayId = parentId ?? t.categoryId;
      categoryTotals[displayId] = (categoryTotals[displayId] ?? 0) + t.amount;
    }

    final total = categoryTotals.values.fold(0.0, (sum, v) => sum + v);
    final sorted = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.take(limit).map((entry) {
      final category = provider.getCategoryById(entry.key);
      return {
        'name': category?.name ?? '未知',
        'amount': entry.value,
        'percentage': total > 0 ? (entry.value / total) * 100 : 0,
      };
    }).toList();
  }

  Widget _buildChartSection(TransactionProvider provider) {
    final categoryData = _getCategoryData(provider);

    if (categoryData.isEmpty) {
      return Container(
        height: 200,
        decoration: NeuStyles.convex(radius: 20),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: NeuStyles.circle(),
                child: Icon(
                  Icons.pie_chart_outline,
                  size: 32,
                  color: AppColors.textHint,
                ),
              ),
              const SizedBox(height: 12),
              Text('暂无统计数据', style: AppTextStyles.bodySecondary),
              const SizedBox(height: 8),
              Text('请先添加记账记录', style: AppTextStyles.caption),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: NeuStyles.convex(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('分类占比', style: AppTextStyles.subtitle),
              Row(
                children: [
                  _buildChartTypeButton(Icons.pie_chart, ChartType.pie),
                  const SizedBox(width: 4),
                  _buildChartTypeButton(Icons.bar_chart, ChartType.bar),
                  const SizedBox(width: 4),
                  _buildChartTypeButton(Icons.show_chart, ChartType.line),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(height: 220, child: _buildChart(categoryData)),
        ],
      ),
    );
  }

  Widget _buildChartTypeButton(IconData icon, ChartType type) {
    final isSelected = _chartType == type;
    return GestureDetector(
      onTap: () => setState(() => _chartType = type),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: isSelected
            ? NeuStyles.pressed(radius: 8)
            : NeuStyles.convex(radius: 8),
        child: Icon(
          icon,
          size: 18,
          color: isSelected ? AppColors.primary : AppColors.textSecondary,
        ),
      ),
    );
  }

  Widget _buildChart(List<Map<String, dynamic>> categoryData) {
    switch (_chartType) {
      case ChartType.pie:
        return _buildPieChart(categoryData);
      case ChartType.bar:
        return _buildBarChart(categoryData);
      case ChartType.line:
        return _buildLineChart();
    }
  }

  Widget _buildPieChart(List<Map<String, dynamic>> categoryData) {
    return PieChart(
      PieChartData(
        sections: categoryData.asMap().entries.map((entry) {
          final index = entry.key;
          final data = entry.value;
          return PieChartSectionData(
            value: data['amount'] as double,
            title: '${(data['percentage'] as double).toStringAsFixed(1)}%',
            color: AppColors.getCategoryColor(index),
            radius: 60,
            titleStyle: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            titlePositionPercentageOffset: 0.55,
          );
        }).toList(),
        centerSpaceRadius: 35,
        sectionsSpace: 2,
      ),
    );
  }

  Widget _buildBarChart(List<Map<String, dynamic>> categoryData) {
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: (categoryData.first['amount'] as double) * 1.2,
        barTouchData: BarTouchData(enabled: false),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                if (value.toInt() >= categoryData.length) return const Text('');
                final name = categoryData[value.toInt()]['name'] as String;
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    name.length > 4 ? '${name.substring(0, 4)}...' : name,
                    style: const TextStyle(fontSize: 10),
                  ),
                );
              },
              reservedSize: 30,
            ),
          ),
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        gridData: FlGridData(show: false),
        barGroups: categoryData.asMap().entries.map((entry) {
          return BarChartGroupData(
            x: entry.key,
            barRods: [
              BarChartRodData(
                toY: entry.value['amount'] as double,
                color: AppColors.getCategoryColor(entry.key),
                width: 20,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(4),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildLineChart() {
    final dailyData = _getDailyData();

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 1,
          getDrawingHorizontalLine: (value) {
            return FlLine(color: AppColors.divider, strokeWidth: 1);
          },
        ),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final date = _viewStartDate.add(Duration(days: value.toInt()));
                return Text(
                  '${date.day}',
                  style: const TextStyle(fontSize: 10),
                );
              },
              reservedSize: 30,
              interval: 5,
            ),
          ),
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        minX: 0,
        maxX: (_viewEndDate.difference(_viewStartDate).inDays).toDouble(),
        minY: 0,
        maxY: (dailyData.values.reduce((a, b) => a > b ? a : b)) * 1.2,
        lineBarsData: [
          LineChartBarData(
            spots: dailyData.entries
                .map((e) => FlSpot(e.key.toDouble(), e.value))
                .toList(),
            isCurved: true,
            color: _selectedType == RecordType.expense
                ? AppColors.expense
                : AppColors.income,
            barWidth: 3,
            dotData: FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color:
                  (_selectedType == RecordType.expense
                          ? AppColors.expense
                          : AppColors.income)
                      .withValues(alpha: 0.1),
            ),
          ),
        ],
      ),
    );
  }

  Map<int, double> _getDailyData() {
    final result = <int, double>{};
    final days = _viewEndDate.difference(_viewStartDate).inDays;

    for (int i = 0; i <= days; i++) {
      final date = _viewStartDate.add(Duration(days: i));
      final nextDate = date.add(const Duration(days: 1));

      final dayTotal = context
          .read<TransactionProvider>()
          .transactions
          .where(
            (t) =>
                t.type == _selectedType &&
                t.date.isAfter(date) &&
                t.date.isBefore(nextDate) &&
                !t.isDeleted,
          )
          .fold(0.0, (sum, t) => sum + t.amount);

      result[i] = dayTotal;
    }

    return result;
  }

  Widget _buildCategoryBreakdown(TransactionProvider provider) {
    final categoryData = _getCategoryData(provider);

    if (categoryData.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      decoration: NeuStyles.convex(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_selectedType == RecordType.expense ? '支出' : '收入'}分类明细',
                  style: AppTextStyles.subtitle,
                ),
                GestureDetector(
                  onTap: _showSortOptions,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: NeuStyles.convex(radius: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.sort,
                          size: 14,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '排序',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          ...categoryData.asMap().entries.map((entry) {
            final index = entry.key;
            final data = entry.value;
            return _buildCategoryItem(
              rank: index + 1,
              categoryName: data['name'] as String,
              subCategoryName: data['subName'] as String?,
              amount: data['amount'] as double,
              percentage: data['percentage'] as double,
              yoyChange: data['yoyChange'] as double?,
              momChange: data['momChange'] as double?,
              color: AppColors.getCategoryColor(index),
            );
          }),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildCategoryList(TransactionProvider provider) {
    return _buildCategoryBreakdown(provider);
  }

  Widget _buildCategoryItem({
    required int rank,
    required String categoryName,
    String? subCategoryName,
    required double amount,
    required double percentage,
    required double? yoyChange,
    required double? momChange,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: NeuStyles.concave(radius: 12),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: NeuStyles.circle(),
            child: Center(
              child: Text(
                rank.toString(),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: rank <= 3 ? color : AppColors.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      subCategoryName != null
                          ? '$categoryName - $subCategoryName'
                          : categoryName,
                      style: AppTextStyles.body,
                    ),
                    Text(
                      '¥${NumberUtils.formatCurrency(amount)}',
                      style: AppTextStyles.body.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: percentage / 100,
                    backgroundColor: AppColors.divider,
                    valueColor: AlwaysStoppedAnimation(color),
                    minHeight: 6,
                  ),
                ),
                if (yoyChange != null || momChange != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      if (yoyChange != null)
                        _buildChangeIndicator('同比', yoyChange),
                      if (yoyChange != null && momChange != null)
                        const SizedBox(width: 12),
                      if (momChange != null)
                        _buildChangeIndicator('环比', momChange),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChangeIndicator(String label, double change) {
    final isIncrease = change > 0;
    final color = _selectedType == RecordType.expense
        ? (isIncrease ? AppColors.expense : AppColors.income)
        : (isIncrease ? AppColors.income : AppColors.expense);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label: ',
          style: TextStyle(fontSize: 10, color: AppColors.textHint),
        ),
        Icon(
          isIncrease ? Icons.arrow_upward : Icons.arrow_downward,
          size: 10,
          color: color,
        ),
        Text(
          '${change.abs().toStringAsFixed(1)}%',
          style: TextStyle(
            fontSize: 10,
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  void _showSortOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('排序方式', style: AppTextStyles.subtitle),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildSortOption('金额从高到低', SortType.amountDesc),
                  _buildSortOption('金额从低到高', SortType.amountAsc),
                  _buildSortOption('按名称排序', SortType.nameAsc),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSortOption(String label, SortType type) {
    final isSelected = _sortType == type;
    return GestureDetector(
      onTap: () {
        setState(() => _sortType = type);
        Navigator.pop(context);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: isSelected
            ? NeuStyles.pressed(radius: 12)
            : NeuStyles.convex(radius: 12),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: isSelected ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _getCategoryData(TransactionProvider provider) {
    final filteredTransactions = _getFilteredTransactions(provider);

    final categoryTotals = <String, Map<String, dynamic>>{};
    for (var t in filteredTransactions) {
      final cat = provider.getCategoryById(t.categoryId);
      final parentId = cat?.parentId;

      if (parentId != null) {
        final key = '${parentId}_${t.categoryId}';
        if (!categoryTotals.containsKey(key)) {
          final parentCat = provider.categories.firstWhere(
            (c) => c.id == parentId,
            orElse: () => cat!,
          );
          categoryTotals[key] = {
            'parentId': parentId,
            'parentName': parentCat.name,
            'subId': t.categoryId,
            'subName': cat?.name,
            'amount': 0.0,
          };
        }
        categoryTotals[key]!['amount'] =
            (categoryTotals[key]!['amount'] as double) + t.amount;
      } else {
        if (!categoryTotals.containsKey(t.categoryId)) {
          categoryTotals[t.categoryId] = {
            'parentId': null,
            'parentName': cat?.name,
            'subId': null,
            'subName': null,
            'amount': 0.0,
          };
        }
        categoryTotals[t.categoryId]!['amount'] =
            (categoryTotals[t.categoryId]!['amount'] as double) + t.amount;
      }
    }

    final total = categoryTotals.values.fold(
      0.0,
      (sum, v) => sum + (v['amount'] as double),
    );

    var sortedCategories = categoryTotals.values.toList();

    switch (_sortType) {
      case SortType.amountDesc:
        sortedCategories.sort(
          (a, b) => (b['amount'] as double).compareTo(a['amount'] as double),
        );
        break;
      case SortType.amountAsc:
        sortedCategories.sort(
          (a, b) => (a['amount'] as double).compareTo(b['amount'] as double),
        );
        break;
      case SortType.nameAsc:
        sortedCategories.sort(
          (a, b) =>
              (a['parentName'] as String).compareTo(b['parentName'] as String),
        );
        break;
    }

    final result = <Map<String, dynamic>>[];
    for (var entry in sortedCategories) {
      final lastYearTotal = _getLastYearCategoryTotal(
        provider,
        entry['subId'] ?? entry['parentId'],
      );
      final lastMonthTotal = _getLastMonthCategoryTotal(
        provider,
        entry['subId'] ?? entry['parentId'],
      );

      final yoyChange = lastYearTotal > 0
          ? (((entry['amount'] as double) - lastYearTotal) /
                lastYearTotal *
                100)
          : null;
      final momChange = lastMonthTotal > 0
          ? (((entry['amount'] as double) - lastMonthTotal) /
                lastMonthTotal *
                100)
          : null;

      result.add({
        'id': entry['subId'] ?? entry['parentId'],
        'name': entry['parentName'],
        'subName': entry['subName'],
        'amount': entry['amount'],
        'percentage': total > 0
            ? ((entry['amount'] as double) / total) * 100
            : 0,
        'yoyChange': yoyChange,
        'momChange': momChange,
      });
    }

    return result;
  }

  double _getLastYearCategoryTotal(
    TransactionProvider provider,
    String? categoryId,
  ) {
    if (categoryId == null) return 0;

    final lastYearStart = DateTime(
      _viewStartDate.year - 1,
      _viewStartDate.month,
      _viewStartDate.day,
    );
    final lastYearEnd = DateTime(
      _viewEndDate.year - 1,
      _viewEndDate.month,
      _viewEndDate.day,
      23,
      59,
      59,
      999,
    );

    return provider.transactions
        .where(
          (t) =>
              t.type == _selectedType &&
              t.categoryId == categoryId &&
              !t.date.isBefore(lastYearStart) &&
              !t.date.isAfter(lastYearEnd) &&
              !t.isDeleted,
        )
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double _getLastMonthCategoryTotal(
    TransactionProvider provider,
    String? categoryId,
  ) {
    if (categoryId == null) return 0;

    final days = _viewEndDate.difference(_viewStartDate).inDays + 1;
    final lastPeriodStart = DateTime(
      _viewStartDate.year,
      _viewStartDate.month,
      _viewStartDate.day,
    ).subtract(Duration(days: days));
    final lastPeriodEnd = DateTime(
      _viewStartDate.year,
      _viewStartDate.month,
      _viewStartDate.day,
    ).subtract(const Duration(days: 1, seconds: 1));

    return provider.transactions
        .where(
          (t) =>
              t.type == _selectedType &&
              t.categoryId == categoryId &&
              !t.date.isBefore(lastPeriodStart) &&
              !t.date.isAfter(lastPeriodEnd) &&
              !t.isDeleted,
        )
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  List<TransactionRecord> _getFilteredTransactions(
    TransactionProvider provider,
  ) {
    final periodStart = DateTime(
      _viewStartDate.year,
      _viewStartDate.month,
      _viewStartDate.day,
    );
    final periodEnd = DateTime(
      _viewEndDate.year,
      _viewEndDate.month,
      _viewEndDate.day,
      23,
      59,
      59,
      999,
    );

    return provider.transactions.where((t) {
      bool matches =
          t.type == _selectedType &&
          !t.date.isBefore(periodStart) &&
          !t.date.isAfter(periodEnd);

      if (_selectedAccountBookId != null) {
        matches = matches && t.accountBookId == _selectedAccountBookId;
      }

      if (_selectedWalletId != null) {
        matches = matches && t.walletId == _selectedWalletId;
      }

      if (_selectedParentCategoryId != null) {
        final cat = provider.getCategoryById(t.categoryId);
        matches =
            matches &&
            (t.categoryId == _selectedParentCategoryId ||
                cat?.parentId == _selectedParentCategoryId);
      }

      if (_selectedSubCategoryId != null) {
        matches = matches && t.categoryId == _selectedSubCategoryId;
      }

      if (_selectedTagIds.isNotEmpty) {
        matches =
            matches && t.tagIds.any((tagId) => _selectedTagIds.contains(tagId));
      }

      return matches && !t.isDeleted;
    }).toList();
  }

  IconData _getCategoryIcon(String? iconName) {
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

  void _exportReport() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('导出统计报表', style: AppTextStyles.subtitle),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildExportOption('Excel', Icons.table_chart, () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Excel导出功能开发中...')),
                    );
                  }),
                  _buildExportOption('PDF', Icons.picture_as_pdf, () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('PDF导出功能开发中...')),
                    );
                  }),
                  _buildExportOption('图片', Icons.image, () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('图片导出功能开发中...')),
                    );
                  }),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExportOption(String label, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: NeuStyles.convex(radius: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: NeuStyles.circle(),
              child: Icon(icon, color: AppColors.primary),
            ),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
