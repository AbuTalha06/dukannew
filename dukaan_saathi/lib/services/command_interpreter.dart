class InterpretedCommand {
  InterpretedCommand({
    required this.intent,
    this.product,
    this.quantity,
    this.sellAll = false,
    this.needsQuantity = false,
    this.amount,
    this.customer,
    this.category,
    this.unit,
    required this.originalMessage,
  });

  final String intent;
  final String? product;
  final int? quantity;
  final bool sellAll;
  final bool needsQuantity;
  final double? amount;
  final String? customer;
  final String? category;
  final String? unit;
  final String originalMessage;

  @override
  String toString() {
    return '{intent: $intent, product: $product, quantity: $quantity, sellAll: $sellAll, needsQuantity: $needsQuantity, amount: $amount, customer: $customer, category: $category, unit: $unit}';
  }
}

class CommandInterpreter {
  InterpretedCommand? interpretCommand(String message) {
    final normalized = _normalize(message);
    if (normalized.isEmpty) return null;

    final showInventory = _parseShowInventory(normalized, message);
    if (showInventory != null) return showInventory;

    final showSales = _parseShowSales(normalized, message);
    if (showSales != null) return showSales;

    final showProfit = _parseShowProfit(normalized, message);
    if (showProfit != null) return showProfit;

    final checkStock = _parseCheckStock(normalized, message);
    if (checkStock != null) return checkStock;

    final udhar = _parseUdhar(normalized, message);
    if (udhar != null) return udhar;

    final expense = _parseExpense(normalized, message);
    if (expense != null) return expense;

    final sale = _parseSale(normalized, message);
    if (sale != null) return sale;

    final addStock = _parseAddStock(normalized, message);
    if (addStock != null) return addStock;

    final addProduct = _parseAddProduct(normalized, message);
    if (addProduct != null) return addProduct;

    return null;
  }

  String normalizeProductName(String raw) {
    var value = _normalize(raw);
    value = value
        .replaceAll(RegExp(r'\b(of|the|to|inventory|stock|product)\b'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    for (final entry in _productSynonyms.entries) {
      if (entry.value.contains(value)) {
        return entry.key;
      }
    }

    // Fuzzy map common typos to known aliases/canonical names.
    String? bestKey;
    var bestDistance = 999;
    for (final entry in _productSynonyms.entries) {
      final candidates = <String>[entry.key, ...entry.value];
      for (final candidate in candidates) {
        final distance = _levenshtein(value, candidate);
        if (distance < bestDistance) {
          bestDistance = distance;
          bestKey = entry.key;
        }
      }
    }
    if (bestKey != null && _isAcceptableDistance(value, bestDistance)) {
      return bestKey;
    }
    return value;
  }

  InterpretedCommand? _parseShowInventory(String input, String original) {
    const keywords = <String>[
      'show inventory',
      'show total inventory',
      'total inventory',
      'show products',
      'list products',
      'inventory list',
      'all products',
      'show invntory',
      'show inventry',
      'total invntory',
      'list prodcts',
    ];
    if (_containsAnyKeyword(input, keywords)) {
      return InterpretedCommand(intent: 'show_inventory', originalMessage: original);
    }
    return null;
  }

  InterpretedCommand? _parseShowSales(String input, String original) {
    const keywords = <String>[
      'show sales',
      'today sales',
      'show today total sales',
      'show todays total sales',
      'today total sales',
      'todays total sales',
      'sales report',
      'sales summary',
      'aaj ka sales',
      'aajka sales',
      'aaj sales',
      'aaj ka sale',
      'aajka sale',
      'aaj sales kitna hua',
      'aaj ka sales kitna hua',
      'aajka sales kitna hua',
      'aaj ka sales kitna hhua',
      'aajka sales kitna hhua',
    ];
    if (_containsAnyKeyword(input, keywords)) {
      return InterpretedCommand(intent: 'show_sales', originalMessage: original);
    }
    return null;
  }

  InterpretedCommand? _parseShowProfit(String input, String original) {
    const keywords = <String>[
      'show profit',
      'today profit',
      'profit report',
      'profit summary',
    ];
    if (_containsAnyKeyword(input, keywords)) {
      return InterpretedCommand(intent: 'show_profit', originalMessage: original);
    }
    return null;
  }

  InterpretedCommand? _parseCheckStock(String input, String original) {
    final checks = <RegExp>[
      RegExp(r'^how\s+much\s+(.+?)\s+(?:is\s+)?left$'),
      RegExp(r'^check\s+stock\s+(?:of\s+)?(.+)$'),
      RegExp(r'^stock\s+left\s+(?:of\s+)?(.+)$'),
      RegExp(r'^stock\s+of\s+(.+)$'),
      RegExp(r'^(?:show\s+)?(.+)\s+stock$'),
      RegExp(r'^kitna\s+(.+)\s+bacha$'),
      RegExp(r'^(.+)\s+kitna\s+bacha$'),
    ];
    for (final pattern in checks) {
      final match = pattern.firstMatch(input);
      if (match == null) continue;
      final rawProduct = (match.group(1) ?? '').trim();
      if (rawProduct.isEmpty) continue;
      return InterpretedCommand(
        intent: 'check_stock',
        product: normalizeProductName(rawProduct),
        originalMessage: original,
      );
    }
    return null;
  }

  InterpretedCommand? _parseAddProduct(String input, String original) {
    final patterns = <RegExp>[
      RegExp(r'^(add|create)\s+new\s+product\s+(.+)$'),
      RegExp(r'^(add|create)\s+product\s+(.+)$'),
      RegExp(r'^add\s+(.+)\s+to\s+(inventory|stock)$'),
      RegExp(r'^(add|create)\s+(.+)$'),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(input);
      if (match == null) continue;
      final raw = (match.group(match.groupCount) ?? '').trim();
      if (raw.isEmpty || _hasNumber(raw)) continue;
      return InterpretedCommand(
        intent: 'add_product',
        product: normalizeProductName(raw),
        originalMessage: original,
      );
    }
    return null;
  }

  InterpretedCommand? _parseAddStock(String input, String original) {
    final patterns = <RegExp>[
      RegExp(
        r'^add\s+(\d+)\s*(kg|g|l|litre|litres|packet|packets|pcs|unit|units)?\s+(?:of\s+)?(.+)$',
      ),
      // 5 maggi add karo
      RegExp(
        r'^(\d+)\s*(kg|g|l|litre|litres|packet|packets|pcs|unit|units)?\s+(.+?)\s+add(?:\s+karo)?$',
      ),
      RegExp(
        r'^restock\s+(.+?)\s+(\d+)\s*(kg|g|l|litre|litres|packet|packets|pcs|unit|units)?$',
      ),
      RegExp(
        r'^increase\s+(.+?)\s+stock\s+by\s+(\d+)\s*(kg|g|l|litre|litres|packet|packets|pcs|unit|units)?$',
      ),
    ];

    final startsLikeStock = input.contains('restock') ||
        input.contains('stock') ||
        input.startsWith('add ') ||
        input.startsWith('increase ');
    if (!startsLikeStock || !_hasNumber(input)) return null;

    for (var i = 0; i < patterns.length; i++) {
      final match = patterns[i].firstMatch(input);
      if (match == null) continue;
      if (i == 0 || i == 1) {
        final quantity = int.tryParse(match.group(1) ?? '');
        final unit = (match.group(2) ?? 'unit').trim();
        final product = normalizeProductName((match.group(3) ?? '').trim());
        if (quantity == null || product.isEmpty) continue;
        return InterpretedCommand(
          intent: 'add_stock',
          quantity: quantity,
          unit: unit,
          product: product,
          originalMessage: original,
        );
      }
      final product = normalizeProductName((match.group(1) ?? '').trim());
      final quantity = int.tryParse(match.group(2) ?? '');
      final unit = (match.group(3) ?? 'unit').trim();
      if (quantity == null || product.isEmpty) continue;
      return InterpretedCommand(
        intent: 'add_stock',
        quantity: quantity,
        unit: unit,
        product: product,
        originalMessage: original,
      );
    }
    return null;
  }

  InterpretedCommand? _parseSale(String input, String original) {
    final sellAllPatterns = <RegExp>[
      RegExp(r'^(sold|sell)\s+(full|all|entire)\s+(.+)$'),
      RegExp(r'^(.+)\s+(full|all)\s+sold$'),
      RegExp(r'^(.+)\s+(poora|pura)\s+(becha|bechi)$'),
    ];
    for (final pattern in sellAllPatterns) {
      final match = pattern.firstMatch(input);
      if (match == null) continue;
      final rawProduct = (match.group(3) ?? match.group(1) ?? '').trim();
      final product = normalizeProductName(rawProduct);
      if (product.isEmpty) continue;
      return InterpretedCommand(
        intent: 'sale',
        product: product,
        sellAll: true,
        unit: 'unit',
        originalMessage: original,
      );
    }

    final patterns = <RegExp>[
      RegExp(r'^sold\s+(\d+)\s*(kg|g|l|packet|packets|pcs|unit|units)?\s+(.+)$'),
      RegExp(r'^sell\s+(\d+)\s*(kg|g|l|packet|packets|pcs|unit|units)?\s+(.+)$'),
      RegExp(r'^(\d+)\s*(kg|g|l|packet|packets|pcs|unit|units)?\s+(.+)\s+(becha|bechi)$'),
      RegExp(r'^(\d+)\s+(.+)\s+sold$'),
    ];
    for (final pattern in patterns) {
      final match = pattern.firstMatch(input);
      if (match == null) continue;
      final quantity = int.tryParse(match.group(1) ?? '');
      if (quantity == null) continue;

      String product;
      String unit;
      if (pattern.pattern.contains('(becha|bechi)')) {
        unit = (match.group(2) ?? 'unit').trim();
        product = normalizeProductName((match.group(3) ?? '').trim());
      } else {
        unit = (match.group(2) ?? 'unit').trim();
        product = normalizeProductName((match.group(3) ?? '').trim());
      }
      if (product.isEmpty) continue;

      return InterpretedCommand(
        intent: 'sale',
        quantity: quantity,
        unit: unit,
        product: product,
        originalMessage: original,
      );
    }

    // sold sugar / sell dhaniya powder -> default quantity 1
    final noQtyPatterns = <RegExp>[
      RegExp(r'^(sold|sell)\s+(.+)$'),
      RegExp(r'^(.+)\s+(becha|bechi)$'),
    ];
    for (final pattern in noQtyPatterns) {
      final match = pattern.firstMatch(input);
      if (match == null) continue;
      final rawProduct = (match.group(2) ?? match.group(1) ?? '').trim();
      final product = normalizeProductName(rawProduct);
      if (product.isEmpty || _looksLikeSaleVerb(product)) continue;
      return InterpretedCommand(
        intent: 'sale',
        quantity: 1,
        unit: 'unit',
        product: product,
        originalMessage: original,
      );
    }

    return null;
  }

  InterpretedCommand? _parseExpense(String input, String original) {
    final p1 = RegExp(r'^expense\s+(\d+(?:\.\d+)?)\s*(.*)$').firstMatch(input);
    if (p1 != null) {
      final amount = double.tryParse(p1.group(1) ?? '');
      final category = (p1.group(2) ?? '').trim();
      if (amount != null) {
        return InterpretedCommand(
          intent: 'expense',
          amount: amount,
          category: category.isEmpty ? 'general' : category,
          originalMessage: original,
        );
      }
    }

    final trailingAmount = RegExp(r'^(.+?)\s+(\d+(?:\.\d+)?)$').firstMatch(input);
    if (trailingAmount != null) {
      final category = (trailingAmount.group(1) ?? '').trim();
      final amount = double.tryParse(trailingAmount.group(2) ?? '');
      if (amount != null && category.isNotEmpty) {
        return InterpretedCommand(
          intent: 'expense',
          amount: amount,
          category: category,
          originalMessage: original,
        );
      }
    }
    return null;
  }

  InterpretedCommand? _parseUdhar(String input, String original) {
    final p1 = RegExp(r'^([a-z ]+)\s+udhar\s+(\d+(?:\.\d+)?)$').firstMatch(input);
    if (p1 != null) {
      final customer = (p1.group(1) ?? '').trim();
      final amount = double.tryParse(p1.group(2) ?? '');
      if (customer.isNotEmpty && amount != null) {
        return InterpretedCommand(
          intent: 'udhar',
          customer: customer,
          amount: amount,
          originalMessage: original,
        );
      }
    }

    final p2 = RegExp(r'^([a-z ]+)\s+took\s+(\d+(?:\.\d+)?)\s+credit$').firstMatch(input);
    if (p2 != null) {
      final customer = (p2.group(1) ?? '').trim();
      final amount = double.tryParse(p2.group(2) ?? '');
      if (customer.isNotEmpty && amount != null) {
        return InterpretedCommand(
          intent: 'udhar',
          customer: customer,
          amount: amount,
          originalMessage: original,
        );
      }
    }

    final p3 = RegExp(r'^udhar\s+(\d+(?:\.\d+)?)\s+([a-z ]+)$').firstMatch(input);
    if (p3 != null) {
      final amount = double.tryParse(p3.group(1) ?? '');
      final customer = (p3.group(2) ?? '').trim();
      if (customer.isNotEmpty && amount != null) {
        return InterpretedCommand(
          intent: 'udhar',
          customer: customer,
          amount: amount,
          originalMessage: original,
        );
      }
    }
    return null;
  }

  String _normalize(String input) {
    var result = input.toLowerCase().trim();
    result = result.replaceAll(RegExp(r'[^\w\s.]'), ' ');
    result = result.replaceAll(RegExp(r'\s+'), ' ').trim();
    for (final filler in _fillers) {
      if (result.startsWith('$filler ')) {
        result = result.substring(filler.length).trimLeft();
      }
    }
    return result;
  }

  bool _hasNumber(String input) => RegExp(r'\d').hasMatch(input);

  bool _containsAnyKeyword(String input, List<String> keywords) {
    for (final keyword in keywords) {
      if (input.contains(keyword)) return true;
      if (_levenshtein(input, keyword) <= 2) return true;
    }
    return false;
  }

  bool _isAcceptableDistance(String source, int distance) {
    if (source.length <= 5) return distance <= 1;
    if (source.length <= 10) return distance <= 2;
    return distance <= 3;
  }

  int _levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    final prev = List<int>.generate(b.length + 1, (i) => i);
    final curr = List<int>.filled(b.length + 1, 0);

    for (var i = 1; i <= a.length; i++) {
      curr[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        curr[j] = _min3(
          curr[j - 1] + 1,
          prev[j] + 1,
          prev[j - 1] + cost,
        );
      }
      for (var j = 0; j <= b.length; j++) {
        prev[j] = curr[j];
      }
    }

    return prev[b.length];
  }

  int _min3(int a, int b, int c) {
    if (a <= b && a <= c) return a;
    if (b <= a && b <= c) return b;
    return c;
  }

  bool _looksLikeSaleVerb(String value) {
    const verbs = <String>{
      'becha',
      'bechi',
      'sold',
      'sell',
      'sale',
      'becho',
      'bech',
    };
    return verbs.contains(value.trim());
  }

  static const List<String> _fillers = <String>[
    'hey',
    'heyy',
    'hello',
    'hi',
    'please',
    'plz',
    'bhai',
    'bro',
    'sir',
    'yaar',
  ];

  static const Map<String, List<String>> _productSynonyms = <String, List<String>>{
    'turmeric powder': <String>['turmeric powder', 'turmeric', 'haldi'],
    'sugar': <String>['sugar', 'chini'],
    'rice': <String>['rice', 'chawal'],
    'wheat flour': <String>['atta', 'wheat flour'],
    'refined oil': <String>['oil', 'tel', 'refined oil'],
  };
}
