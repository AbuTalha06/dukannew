class ParsedCommand {
  ParsedCommand({
    required this.intent,
    this.product,
    this.quantity,
    this.unit,
    this.amount,
    this.category,
    this.customer,
  });

  final String intent;
  final String? product;
  final int? quantity;
  final String? unit;
  final double? amount;
  final String? category;
  final String? customer;

  @override
  String toString() {
    return '{intent: $intent, product: $product, quantity: $quantity, unit: $unit, amount: $amount, category: $category, customer: $customer}';
  }
}

class CommandParser {
  ParsedCommand? parseAddProductCommand(String input) {
    final normalized = _stripFillerPrefix(_normalize(input));

    final patterns = <RegExp>[
      RegExp(r'^(add|create)\s+product\s+([a-zA-Z ]+)$'),
      RegExp(r'^add\s+([a-zA-Z ]+)\s+to\s+(inventory|stock)$'),
      RegExp(r'^add\s+([a-zA-Z ]+)$'),
      RegExp(r'^create\s+([a-zA-Z ]+)$'),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(normalized);
      if (match == null) continue;

      final candidate = (match.group(match.groupCount > 1 ? 2 : 1) ?? '').trim();
      if (candidate.isEmpty) continue;

      // Reject if this is likely stock command with number.
      if (_hasNumber(candidate)) continue;

      return ParsedCommand(
        intent: 'add_product',
        product: candidate,
      );
    }

    return null;
  }

  ParsedCommand? parseStockCommand(String input) {
    final normalized = _stripFillerPrefix(_normalize(input));

    // add 10 sugar / add 5kg sugar / add 5 kg of sugar
    final addPattern = RegExp(
      r'^add\s+(\d+)\s*(kg|g|l|litre|litres|packet|packets|pcs|unit|units)?\s+(?:of\s+)?([a-zA-Z ]+)$',
    );
    final addMatch = addPattern.firstMatch(normalized);
    if (addMatch != null) {
      final quantity = int.tryParse(addMatch.group(1) ?? '');
      final unit = (addMatch.group(2) ?? 'unit').trim();
      final product = (addMatch.group(3) ?? '').trim();
      if (quantity != null && product.isNotEmpty) {
        return ParsedCommand(
          intent: 'add_stock',
          quantity: quantity,
          unit: unit,
          product: product,
        );
      }
    }

    // restock sugar 10
    final restockPattern = RegExp(
      r'^restock\s+([a-zA-Z ]+)\s+(\d+)\s*(kg|g|l|litre|litres|packet|packets|pcs|unit|units)?$',
    );
    final restockMatch = restockPattern.firstMatch(normalized);
    if (restockMatch != null) {
      final product = (restockMatch.group(1) ?? '').trim();
      final quantity = int.tryParse(restockMatch.group(2) ?? '');
      final unit = (restockMatch.group(3) ?? 'unit').trim();
      if (quantity != null && product.isNotEmpty) {
        return ParsedCommand(
          intent: 'add_stock',
          quantity: quantity,
          unit: unit,
          product: product,
        );
      }
    }

    // increase sugar stock by 10
    final increasePattern = RegExp(
      r'^increase\s+([a-zA-Z ]+)\s+stock\s+by\s+(\d+)\s*(kg|g|l|litre|litres|packet|packets|pcs|unit|units)?$',
    );
    final increaseMatch = increasePattern.firstMatch(normalized);
    if (increaseMatch != null) {
      final product = (increaseMatch.group(1) ?? '').trim();
      final quantity = int.tryParse(increaseMatch.group(2) ?? '');
      final unit = (increaseMatch.group(3) ?? 'unit').trim();
      if (quantity != null && product.isNotEmpty) {
        return ParsedCommand(
          intent: 'add_stock',
          quantity: quantity,
          unit: unit,
          product: product,
        );
      }
    }

    return null;
  }

  ParsedCommand? parseSaleCommand(String input) {
    final normalized = _stripFillerPrefix(_normalize(input));

    final patterns = <RegExp>[
      // 10kg chini bechi
      RegExp(
        r'^(\d+)\s*(kg|g|l|litre|litres|packet|packets|pcs|piece|pieces)?\s+([a-zA-Z ]+)\s+(becha|bechi)$',
      ),
      // sold 3 maggi
      RegExp(r'^sold\s+(\d+)\s+([a-zA-Z ]+)$'),
      // sell 5 biscuit
      RegExp(r'^sell\s+(\d+)\s+([a-zA-Z ]+)$'),
      // 2 sugar becha
      RegExp(r'^(\d+)\s+([a-zA-Z ]+)\s+(becha|bechi)$'),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(normalized);
      if (match == null) continue;

      if (pattern.pattern.contains('sold') || pattern.pattern.contains('sell')) {
        final quantity = int.tryParse(match.group(1) ?? '');
        final product = (match.group(2) ?? '').trim();
        if (quantity != null && product.isNotEmpty) {
          return ParsedCommand(
            intent: 'sale',
            quantity: quantity,
            product: product,
            unit: 'unit',
          );
        }
        continue;
      }

      final quantity = int.tryParse(match.group(1) ?? '');
      final isUnitPattern = match.groupCount >= 4 && (match.group(4) == 'becha' || match.group(4) == 'bechi');
      final unit = isUnitPattern ? (match.group(2) ?? 'unit').trim() : 'unit';
      final product = isUnitPattern ? (match.group(3) ?? '').trim() : (match.group(2) ?? '').trim();

      if (quantity != null && product.isNotEmpty) {
        return ParsedCommand(
          intent: 'sale',
          quantity: quantity,
          unit: unit,
          product: product,
        );
      }
    }

    return null;
  }

  ParsedCommand? parseStockQueryCommand(String input) {
    final normalized = _stripFillerPrefix(_normalize(input));

    final patterns = <RegExp>[
      // how much sugar left / how much sugar is left
      RegExp(r'^how\s+much\s+([a-zA-Z ]+?)\s+(?:is\s+)?left$'),
      // stock of sugar
      RegExp(r'^stock\s+of\s+([a-zA-Z ]+)$'),
      // show sugar stock / sugar stock
      RegExp(r'^(?:show\s+)?([a-zA-Z ]+)\s+stock$'),
      // kitna sugar bacha / sugar kitna bacha
      RegExp(r'^kitna\s+([a-zA-Z ]+)\s+bacha$'),
      RegExp(r'^([a-zA-Z ]+)\s+kitna\s+bacha$'),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(normalized);
      if (match == null) continue;
      final product = (match.group(1) ?? '').trim();
      if (product.isEmpty) continue;
      return ParsedCommand(
        intent: 'stock_query',
        product: product,
      );
    }

    return null;
  }

  ParsedCommand? parseExpenseCommand(String input) {
    final normalized = _stripFillerPrefix(_normalize(input));

    // expense 200
    final expenseAmount = RegExp(r'^expense\s+(\d+(?:\.\d+)?)$');
    final expenseAmountMatch = expenseAmount.firstMatch(normalized);
    if (expenseAmountMatch != null) {
      final amount = double.tryParse(expenseAmountMatch.group(1) ?? '');
      if (amount != null) {
        return ParsedCommand(intent: 'expense', amount: amount, category: 'general');
      }
    }

    // expense 200 transport
    final expenseWithCategory = RegExp(r'^expense\s+(\d+(?:\.\d+)?)\s+(.+)$');
    final expenseWithCategoryMatch = expenseWithCategory.firstMatch(normalized);
    if (expenseWithCategoryMatch != null) {
      final amount = double.tryParse(expenseWithCategoryMatch.group(1) ?? '');
      final category = (expenseWithCategoryMatch.group(2) ?? '').trim();
      if (amount != null && category.isNotEmpty) {
        return ParsedCommand(intent: 'expense', amount: amount, category: category);
      }
    }

    // transport 100 / bijli bill 500
    final trailingAmount = RegExp(r'^(.+?)\s+(\d+(?:\.\d+)?)$');
    final trailingMatch = trailingAmount.firstMatch(normalized);
    if (trailingMatch != null) {
      final category = (trailingMatch.group(1) ?? '').trim();
      final amount = double.tryParse(trailingMatch.group(2) ?? '');
      if (category.isNotEmpty && amount != null) {
        return ParsedCommand(intent: 'expense', amount: amount, category: category);
      }
    }

    return null;
  }

  ParsedCommand? parseUdharCommand(String input) {
    final normalized = _stripFillerPrefix(_normalize(input));

    // ramesh udhar 200
    final pattern1 = RegExp(r'^([a-zA-Z ]+)\s+udhar\s+(\d+(?:\.\d+)?)$');
    final m1 = pattern1.firstMatch(normalized);
    if (m1 != null) {
      final customer = (m1.group(1) ?? '').trim();
      final amount = double.tryParse(m1.group(2) ?? '');
      if (customer.isNotEmpty && amount != null) {
        return ParsedCommand(intent: 'udhar', customer: customer, amount: amount);
      }
    }

    // ramesh took 200 credit
    final pattern2 = RegExp(r'^([a-zA-Z ]+)\s+took\s+(\d+(?:\.\d+)?)\s+credit$');
    final m2 = pattern2.firstMatch(normalized);
    if (m2 != null) {
      final customer = (m2.group(1) ?? '').trim();
      final amount = double.tryParse(m2.group(2) ?? '');
      if (customer.isNotEmpty && amount != null) {
        return ParsedCommand(intent: 'udhar', customer: customer, amount: amount);
      }
    }

    // udhar 200 ramesh
    final pattern3 = RegExp(r'^udhar\s+(\d+(?:\.\d+)?)\s+([a-zA-Z ]+)$');
    final m3 = pattern3.firstMatch(normalized);
    if (m3 != null) {
      final amount = double.tryParse(m3.group(1) ?? '');
      final customer = (m3.group(2) ?? '').trim();
      if (customer.isNotEmpty && amount != null) {
        return ParsedCommand(intent: 'udhar', customer: customer, amount: amount);
      }
    }

    return null;
  }

  String _normalize(String input) => input.toLowerCase().trim();

  String _stripFillerPrefix(String input) {
    var result = input.trim();
    const fillers = <String>[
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
    bool changed = true;
    while (changed) {
      changed = false;
      for (final filler in fillers) {
        if (result.startsWith('$filler ')) {
          result = result.substring(filler.length).trimLeft();
          changed = true;
        }
      }
    }
    return result;
  }

  bool _hasNumber(String input) => RegExp(r'\d').hasMatch(input);
}
