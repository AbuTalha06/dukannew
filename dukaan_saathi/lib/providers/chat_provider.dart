import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_recognition_result.dart';

import '../models/message_model.dart';
import '../providers/customer_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/expense_provider.dart';
import '../providers/product_provider.dart';
import '../providers/sales_provider.dart';
import '../services/command_parser_service.dart';
import '../services/voice_service.dart';
import '../utils/app_logger.dart';

class ChatProvider extends ChangeNotifier {
  ChatProvider({
    required VoiceService voiceService,
    required CommandParserService commandParser,
    required ProductProvider productProvider,
    required SalesProvider salesProvider,
    required ExpenseProvider expenseProvider,
    required CustomerProvider customerProvider,
    required DashboardProvider dashboardProvider,
  })  : _voiceService = voiceService,
        _commandParser = commandParser,
        _productProvider = productProvider,
        _salesProvider = salesProvider,
        _expenseProvider = expenseProvider,
        _customerProvider = customerProvider,
        _dashboardProvider = dashboardProvider {
    _seedMessages();
  }

  final VoiceService _voiceService;
  final CommandParserService _commandParser;
  final ProductProvider _productProvider;
  final SalesProvider _salesProvider;
  final ExpenseProvider _expenseProvider;
  final CustomerProvider _customerProvider;
  final DashboardProvider _dashboardProvider;

  final List<MessageModel> _messages = [];
  bool _isListening = false;

  List<MessageModel> get messages => List.unmodifiable(_messages);
  bool get isListening => _isListening;

  Future<void> init() async {
    _productProvider.getProducts();
    _salesProvider.getSales();
    _expenseProvider.getExpenses();
    _customerProvider.getCustomers();
    await _dashboardProvider.refresh();
    await _voiceService.initialize();
  }

  Future<void> sendUserMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    _messages.add(
      MessageModel(
        id: _id(),
        sender: MessageSender.user,
        messageText: trimmed,
        timestamp: DateTime.now(),
      ),
    );
    notifyListeners();

    try {
      final response = await _processCommand(trimmed);
      _messages.add(
        MessageModel(
          id: _id(),
          sender: MessageSender.bot,
          messageText: response,
          timestamp: DateTime.now(),
          messageType: MessageType.success,
        ),
      );
      await _dashboardProvider.refresh();
      notifyListeners();
    } catch (_) {
      _messages.add(
        MessageModel(
          id: _id(),
          sender: MessageSender.bot,
          messageText: 'Something went wrong. Please try again.',
          timestamp: DateTime.now(),
          messageType: MessageType.error,
        ),
      );
      notifyListeners();
    }
  }

  Future<void> toggleVoice() async {
    if (_isListening) {
      await _voiceService.stopListening();
      _isListening = false;
      notifyListeners();
      return;
    }

    _isListening = true;
    notifyListeners();

    await _voiceService.startListening(onResult: _onVoiceResult);
  }

  void _onVoiceResult(SpeechRecognitionResult result) {
    if (result.finalResult && result.recognizedWords.trim().isNotEmpty) {
      _isListening = false;
      sendUserMessage(result.recognizedWords.trim());
    }
    notifyListeners();
  }

  Future<String> _processCommand(String input) async {
    final stock = _commandParser.parseStock(input);
    if (stock != null && stock.productName != null && stock.quantity != null) {
      final existing = _productProvider.findByName(stock.productName!);
      if (existing == null) {
        await _productProvider.addProduct(
          name: stock.productName!,
          price: 0,
          stockQuantity: stock.quantity!,
        );
      } else {
        await _productProvider.updateStock(
          productId: existing.id,
          quantityToAdd: stock.quantity!,
        );
      }
      AppLogger.log('Stock updated: ${stock.quantity}');
      return 'Got it! ${stock.quantity} units of ${stock.productName} added to stock.';
    }

    final sale = _commandParser.parseSale(input);
    if (sale != null && sale.productName != null && sale.quantity != null) {
      final product = _productProvider.findByName(sale.productName!);
      if (product == null) {
        throw Exception('Product not found');
      }
      final total = (sale.amount ?? (product.price * sale.quantity!));
      final ok = await _salesProvider.recordSale(
        productId: product.id,
        quantity: sale.quantity!,
        totalAmount: total,
        paymentMode: sale.paymentMode ?? 'Cash',
      );
      if (!ok) throw Exception('Sale failed');
      return 'Sale recorded: ₹${total.toStringAsFixed(0)}\nMode: ${sale.paymentMode ?? 'Cash'}';
    }

    final expense = _commandParser.parseExpense(input);
    if (expense != null && expense.amount != null && expense.category != null) {
      final ok = await _expenseProvider.recordExpense(
        category: expense.category!,
        amount: expense.amount!,
      );
      if (!ok) throw Exception('Expense failed');
      return 'Expense saved: ₹${expense.amount!.toStringAsFixed(0)} (${expense.category})';
    }

    final udhar = _commandParser.parseUdhar(input);
    if (udhar != null && udhar.amount != null && udhar.customerName != null) {
      final ok = await _customerProvider.recordUdhar(
        customerName: udhar.customerName!,
        amount: udhar.amount!,
      );
      if (!ok) throw Exception('Udhar failed');
      return 'Udhar saved: ₹${udhar.amount!.toStringAsFixed(0)} for ${udhar.customerName}';
    }

    return 'Command not recognized. Try stock/sale/expense/udhar format.';
  }

  void _seedMessages() {
    _messages.add(
      MessageModel(
        id: _id(),
        sender: MessageSender.bot,
        messageText: 'Namaste! You can add stock, record sale, expense, or udhar.',
        timestamp: DateTime.now(),
        messageType: MessageType.system,
      ),
    );
  }

  String _id() => DateTime.now().microsecondsSinceEpoch.toString();
}
