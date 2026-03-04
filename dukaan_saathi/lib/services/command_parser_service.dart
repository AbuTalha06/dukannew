class ParsedCommand {
  ParsedCommand({
    required this.type,
    this.productName,
    this.customerName,
    this.quantity,
    this.amount,
    this.paymentMode,
    this.category,
  });

  final String type;
  final String? productName;
  final String? customerName;
  final int? quantity;
  final double? amount;
  final String? paymentMode;
  final String? category;
}

class CommandParserService {
  ParsedCommand? parseSale(String input) {
    final normalized = input.toLowerCase().trim();
    final english = RegExp(r'sold\s+(\d+)\s+(.+?)\s+for\s+(\d+)');
    final englishMatch = english.firstMatch(normalized);
    if (englishMatch != null) {
      final qty = int.tryParse(englishMatch.group(1) ?? '');
      final product = englishMatch.group(2)?.trim();
      final amount = double.tryParse(englishMatch.group(3) ?? '');
      if (qty == null || product == null || product.isEmpty) return null;
      return ParsedCommand(
        type: 'sale',
        quantity: qty,
        productName: _title(product),
        amount: amount ?? 0,
        paymentMode: normalized.contains('cash') ? 'Cash' : 'Unknown',
      );
    }

    final hindi = RegExp(
      r'(\d+)\s*(kg|packet|packets|pcs|units)?\s+(.+?)\s+bechi(?:\s+(cash|upi|online))?(?:\s+mein)?(?:\s+(\d+))?',
    );
    final hindiMatch = hindi.firstMatch(normalized);
    if (hindiMatch == null) return null;

    final qty = int.tryParse(hindiMatch.group(1) ?? '');
    final product = hindiMatch.group(3)?.trim();
    final amount = double.tryParse(hindiMatch.group(5) ?? '');
    final paymentMode = hindiMatch.group(4);
    if (qty == null || product == null || product.isEmpty) return null;

    return ParsedCommand(
      type: 'sale',
      quantity: qty,
      productName: _title(product),
      amount: amount,
      paymentMode: paymentMode == null ? 'Cash' : _title(paymentMode),
    );
  }

  ParsedCommand? parseStock(String input) {
    final normalized = input.toLowerCase().trim();
    final english = RegExp(r'add\s+(\d+)\s+.*?(?:of\s+)?(.+?)\s+to\s+stock');
    final englishMatch = english.firstMatch(normalized);
    if (englishMatch != null) {
      final qty = int.tryParse(englishMatch.group(1) ?? '');
      final name = englishMatch.group(2)?.trim();
      if (qty == null || name == null || name.isEmpty) return null;
      return ParsedCommand(
        type: 'stock',
        quantity: qty,
        productName: _title(name),
      );
    }

    final hindi = RegExp(r'(\d+)\s*(kg|packet|packets|pcs|units)?\s+(.+?)\s+add');
    final hindiMatch = hindi.firstMatch(normalized);
    if (hindiMatch == null) return null;
    final qty = int.tryParse(hindiMatch.group(1) ?? '');
    final name = hindiMatch.group(3)?.trim();
    if (qty == null || name == null || name.isEmpty) return null;
    return ParsedCommand(
      type: 'stock',
      quantity: qty,
      productName: _title(name),
    );
  }

  ParsedCommand? parseExpense(String input) {
    final normalized = input.toLowerCase().trim();
    final reg = RegExp(r'expense\s+(\d+)\s+(.+)');
    final match = reg.firstMatch(normalized);
    if (match == null) return null;

    final amount = double.tryParse(match.group(1) ?? '');
    final category = match.group(2)?.trim();
    if (amount == null || category == null || category.isEmpty) return null;

    return ParsedCommand(
      type: 'expense',
      amount: amount,
      category: _title(category),
    );
  }

  ParsedCommand? parseUdhar(String input) {
    final normalized = input.toLowerCase().trim();
    final reg = RegExp(r'udhar\s+(\d+)\s+to\s+(.+)');
    final match = reg.firstMatch(normalized);
    if (match == null) return null;

    final amount = double.tryParse(match.group(1) ?? '');
    final customerName = match.group(2)?.trim();
    if (amount == null || customerName == null || customerName.isEmpty) return null;

    return ParsedCommand(
      type: 'udhar',
      amount: amount,
      customerName: _title(customerName),
    );
  }

  String _title(String value) {
    final t = value.trim();
    if (t.isEmpty) return t;
    return t[0].toUpperCase() + t.substring(1);
  }
}
