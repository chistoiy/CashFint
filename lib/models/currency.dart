class Currency {
  final String code;
  final String name;
  final String symbol;
  final double exchangeRateToDefault;

  const Currency({
    required this.code,
    required this.name,
    required this.symbol,
    this.exchangeRateToDefault = 1.0,
  });

  Currency copyWith({
    String? code,
    String? name,
    String? symbol,
    double? exchangeRateToDefault,
  }) {
    return Currency(
      code: code ?? this.code,
      name: name ?? this.name,
      symbol: symbol ?? this.symbol,
      exchangeRateToDefault:
          exchangeRateToDefault ?? this.exchangeRateToDefault,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'name': name,
      'symbol': symbol,
      'exchangeRateToDefault': exchangeRateToDefault,
    };
  }

  factory Currency.fromMap(Map<String, dynamic> map) {
    return Currency(
      code: map['code'] as String,
      name: map['name'] as String,
      symbol: map['symbol'] as String,
      exchangeRateToDefault: (map['exchangeRateToDefault'] as double?) ?? 1.0,
    );
  }

  static const List<Currency> defaultCurrencies = [
    Currency(code: 'CNY', name: '人民币', symbol: '¥'),
    Currency(code: 'USD', name: '美元', symbol: '\$'),
    Currency(code: 'EUR', name: '欧元', symbol: '€'),
    Currency(code: 'JPY', name: '日元', symbol: '¥'),
    Currency(code: 'GBP', name: '英镑', symbol: '£'),
    Currency(code: 'KRW', name: '韩元', symbol: '₩'),
    Currency(code: 'HKD', name: '港币', symbol: 'HK\$'),
    Currency(code: 'TWD', name: '新台币', symbol: 'NT\$'),
    Currency(code: 'SGD', name: '新加坡元', symbol: 'S\$'),
    Currency(code: 'AUD', name: '澳大利亚元', symbol: 'A\$'),
    Currency(code: 'CAD', name: '加拿大元', symbol: 'C\$'),
    Currency(code: 'CHF', name: '瑞士法郎', symbol: 'CHF'),
  ];
}
