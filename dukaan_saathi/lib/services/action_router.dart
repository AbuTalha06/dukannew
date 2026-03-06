import '../models/product_model.dart';
import '../providers/customer_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/expense_provider.dart';
import '../providers/product_provider.dart';
import '../providers/sales_provider.dart';
import 'command_interpreter.dart';
import 'sales_report_service.dart';
import 'sales_service.dart';

class ActionRouteResult {
  ActionRouteResult({
    required this.success,
    required this.message,
    this.handled = true,
  });

  final bool success;
  final String message;
  final bool handled;
}

class ActionRouter {
  ActionRouter({
    required CommandInterpreter interpreter,
    required ProductProvider productProvider,
    required SalesProvider salesProvider,
    required ExpenseProvider expenseProvider,
    required CustomerProvider customerProvider,
    required DashboardProvider dashboardProvider,
    required SalesService salesService,
    required SalesReportService salesReportService,
  })  : _interpreter = interpreter,
        _productProvider = productProvider,
        _salesProvider = salesProvider,
        _expenseProvider = expenseProvider,
        _customerProvider = customerProvider,
        _dashboardProvider = dashboardProvider,
        _salesService = salesService,
        _salesReportService = salesReportService;

  final CommandInterpreter _interpreter;
  final ProductProvider _productProvider;
  final SalesProvider _salesProvider;
  final ExpenseProvider _expenseProvider;
  final CustomerProvider _customerProvider;
  final DashboardProvider _dashboardProvider;
  final SalesService _salesService;
  final SalesReportService _salesReportService;

  Future<ActionRouteResult> route(InterpretedCommand? command) async {
    if (command == null) {
      return ActionRouteResult(
        success: false,
        handled: false,
        message: "Sorry, I didn't understand. Try: add sugar, add 5 sugar, show inventory",
      );
    }

    switch (command.intent) {
      case 'add_product':
        return _handleAddProduct(command);
      case 'add_stock':
        return _handleAddStock(command);
      case 'sale':
        return _handleSale(command);
      case 'expense':
        return _handleExpense(command);
      case 'udhar':
        return _handleUdhar(command);
      case 'check_stock':
        return _handleCheckStock(command);
      case 'show_inventory':
        return _handleShowInventory();
      case 'show_sales':
        return _handleShowSales(command);
      case 'show_profit':
        return _handleShowProfit();
      default:
        return ActionRouteResult(
          success: false,
          handled: false,
          message: "Sorry, I didn't understand. Try: add sugar, add 5 sugar, show inventory",
        );
    }
  }

  Future<ActionRouteResult> _handleAddProduct(InterpretedCommand command) async {
    final product = command.product;
    if (product == null || product.isEmpty) {
      return ActionRouteResult(success: false, message: 'Invalid product name');
    }

    final existing = _findProduct(product);
    if (existing != null) {
      return ActionRouteResult(
        success: true,
        message: 'Product "${existing.name}" already exists in inventory',
      );
    }

    final ok = await _productProvider.addProduct(
      name: product,
      category: 'General',
      buyingPrice: 0,
      sellingPrice: 1,
      quantity: 0,
    );

    if (!ok) {
      return ActionRouteResult(success: false, message: 'Something went wrong. Please try again.');
    }

    return ActionRouteResult(success: true, message: 'Product "$product" added to inventory');
  }

  Future<ActionRouteResult> _handleAddStock(InterpretedCommand command) async {
    final product = command.product;
    final quantity = command.quantity;
    if (product == null || quantity == null || quantity <= 0) {
      return ActionRouteResult(success: false, message: 'Invalid stock command');
    }

    final existing = _findProduct(product);
    if (existing == null) {
      final ok = await _productProvider.addProduct(
        name: product,
        category: 'General',
        buyingPrice: 0,
        sellingPrice: 1,
        quantity: quantity,
      );
      if (!ok) {
        return ActionRouteResult(success: false, message: 'Something went wrong. Please try again.');
      }
    } else {
      final ok = await _productProvider.updateStock(
        productId: existing.id,
        quantityToAdd: quantity,
      );
      if (!ok) {
        return ActionRouteResult(success: false, message: 'Something went wrong. Please try again.');
      }
    }

    return ActionRouteResult(success: true, message: 'Stock updated: $product +$quantity');
  }

  Future<ActionRouteResult> _handleSale(InterpretedCommand command) async {
    final product = command.product;
    var quantity = command.quantity;
    if (product == null || product.isEmpty) {
      return ActionRouteResult(success: false, message: 'Invalid sale command');
    }

    if (command.needsQuantity) {
      return ActionRouteResult(
        success: false,
        message: 'How many $product sold? Example: sell 2 $product',
      );
    }

    if (command.sellAll) {
      final existing = _findProduct(product);
      if (existing == null) {
        return ActionRouteResult(success: false, message: "Product '$product' not found in inventory");
      }
      if (existing.quantity <= 0) {
        return ActionRouteResult(success: false, message: 'Not enough stock available');
      }
      quantity = existing.quantity;
    }

    if (quantity == null || quantity <= 0) {
      return ActionRouteResult(success: false, message: 'Invalid sale command');
    }

    final result = await _salesService.recordSale(
      productName: product,
      quantity: quantity,
      unit: command.unit ?? 'unit',
      paymentMode: 'Cash',
    );
    if (result.success) {
      await _dashboardProvider.refresh();
    }
    return ActionRouteResult(success: result.success, message: result.message);
  }

  Future<ActionRouteResult> _handleExpense(InterpretedCommand command) async {
    if (command.amount == null || command.amount! <= 0) {
      return ActionRouteResult(success: false, message: 'Invalid expense amount');
    }
    final ok = await _expenseProvider.recordExpense(
      category: command.category ?? 'general',
      amount: command.amount!,
    );
    if (!ok) {
      return ActionRouteResult(success: false, message: 'Something went wrong. Please try again.');
    }
    await _dashboardProvider.refresh();
    return ActionRouteResult(
      success: true,
      message: 'Expense saved: ₹${command.amount!.toStringAsFixed(0)} (${command.category ?? 'general'})',
    );
  }

  Future<ActionRouteResult> _handleUdhar(InterpretedCommand command) async {
    if (command.customer == null || command.customer!.isEmpty || command.amount == null || command.amount! <= 0) {
      return ActionRouteResult(success: false, message: 'Invalid udhar command');
    }
    final ok = await _customerProvider.recordUdhar(
      customerName: command.customer!,
      amount: command.amount!,
    );
    if (!ok) {
      return ActionRouteResult(success: false, message: 'Something went wrong. Please try again.');
    }
    await _dashboardProvider.refresh();
    return ActionRouteResult(
      success: true,
      message: 'Udhar saved: ₹${command.amount!.toStringAsFixed(0)} for ${command.customer}',
    );
  }

  Future<ActionRouteResult> _handleCheckStock(InterpretedCommand command) async {
    final product = command.product;
    if (product == null || product.isEmpty) {
      return ActionRouteResult(success: false, message: 'Invalid stock query');
    }
    final existing = _findProduct(product);
    if (existing == null) {
      return ActionRouteResult(success: false, message: "Product '$product' not found in inventory");
    }
    return ActionRouteResult(success: true, message: 'Stock left: ${existing.name} ${existing.stockQuantity}');
  }

  Future<ActionRouteResult> _handleShowInventory() async {
    final products = _productProvider.products;
    if (products.isEmpty) {
      return ActionRouteResult(success: true, message: 'Inventory is empty.');
    }

    final totalUnits = products.fold<int>(0, (sum, item) => sum + item.stockQuantity);
    final lowStockCount = products.where((item) => item.stockQuantity <= item.lowStockThreshold).length;

    final lines = products
        .map((item) => '${item.name} - ${item.stockQuantity}')
        .take(20)
        .toList();
    final suffix = products.length > 20 ? '\n...and ${products.length - 20} more products' : '';

    return ActionRouteResult(
      success: true,
      message:
          'Inventory (${products.length} products, $totalUnits units, low stock $lowStockCount):\n${lines.join('\n')}$suffix',
    );
  }

  Future<ActionRouteResult> _handleShowSales(InterpretedCommand command) async {
    await _dashboardProvider.refresh();
    final todaySales = _dashboardProvider.todaySales;
    final saleCount = _salesProvider.sales.length;
    final wantsPdf = _wantsPdfReport(command.originalMessage);
    if (wantsPdf) {
      await _salesReportService.generateAndShareTodaySalesPdf();
      return ActionRouteResult(
        success: true,
        message:
            'Today sales: ₹${todaySales.toStringAsFixed(0)} ($saleCount records). PDF report generated.',
      );
    }
    return ActionRouteResult(
      success: true,
      message: 'Today sales: ₹${todaySales.toStringAsFixed(0)} ($saleCount records)',
    );
  }

  Future<ActionRouteResult> _handleShowProfit() async {
    await _dashboardProvider.refresh();
    final profit = _dashboardProvider.todayProfit;
    return ActionRouteResult(
      success: true,
      message: 'Today profit: ₹${profit.toStringAsFixed(0)}',
    );
  }

  ProductModel? _findProduct(String inputName) {
    final normalizedInput = _interpreter.normalizeProductName(inputName);
    ProductModel? bestMatch;
    var bestDistance = 999;

    for (final product in _productProvider.products) {
      final normalizedProduct = _interpreter.normalizeProductName(product.name);
      if (normalizedInput == normalizedProduct) {
        return product;
      }

      // Soft match for misspellings like "turmaric" -> "turmeric".
      if (normalizedProduct.contains(normalizedInput) || normalizedInput.contains(normalizedProduct)) {
        return product;
      }

      final distance = _levenshtein(normalizedInput, normalizedProduct);
      if (distance < bestDistance) {
        bestDistance = distance;
        bestMatch = product;
      }
    }

    if (bestMatch != null && _isAcceptableDistance(normalizedInput, bestDistance)) {
      return bestMatch;
    }
    return null;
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

  bool _wantsPdfReport(String input) {
    final normalized = input.toLowerCase();
    final isTodaySalesSummary =
        normalized.contains('today') && normalized.contains('sales') && normalized.contains('total');
    return normalized.contains('pdf') ||
        normalized.contains('report') ||
        normalized.contains('export') ||
        isTodaySalesSummary;
  }
}
