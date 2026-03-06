import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_recognition_result.dart';

import '../models/message_model.dart';
import '../providers/customer_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/expense_provider.dart';
import '../providers/product_provider.dart';
import '../providers/sales_provider.dart';
import '../services/action_router.dart';
import '../services/command_interpreter.dart';
import '../services/voice_service.dart';

class ChatProvider extends ChangeNotifier {
  ChatProvider({
    required VoiceService voiceService,
    required CommandInterpreter commandInterpreter,
    required ActionRouter actionRouter,
    required ProductProvider productProvider,
    required SalesProvider salesProvider,
    required ExpenseProvider expenseProvider,
    required CustomerProvider customerProvider,
    required DashboardProvider dashboardProvider,
  })  : _voiceService = voiceService,
        _commandInterpreter = commandInterpreter,
        _actionRouter = actionRouter,
        _productProvider = productProvider,
        _salesProvider = salesProvider,
        _expenseProvider = expenseProvider,
        _customerProvider = customerProvider,
        _dashboardProvider = dashboardProvider {
    _seedMessages();
  }

  final VoiceService _voiceService;
  final CommandInterpreter _commandInterpreter;
  final ActionRouter _actionRouter;
  final ProductProvider _productProvider;
  final SalesProvider _salesProvider;
  final ExpenseProvider _expenseProvider;
  final CustomerProvider _customerProvider;
  final DashboardProvider _dashboardProvider;

  final List<MessageModel> _messages = [];
  bool _isListening = false;
  String? _pendingSaleProduct;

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

    final response = await _processCommand(trimmed);
    _messages.add(
      MessageModel(
        id: _id(),
        sender: MessageSender.bot,
        messageText: response.message,
        timestamp: DateTime.now(),
        messageType: response.success ? MessageType.success : MessageType.error,
      ),
    );

    if (response.success) {
      await _dashboardProvider.refresh();
    }
    notifyListeners();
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

  Future<_CommandResult> _processCommand(String input) async {
    // ignore: avoid_print
    print('User input: $input');

    // Follow-up handler: if previous sale asked for quantity, accept number-only or word-number reply.
    if (_pendingSaleProduct != null) {
      final qty = _extractQuantity(input);
      if (qty != null && qty > 0) {
        final followUp = InterpretedCommand(
          intent: 'sale',
          product: _pendingSaleProduct!,
          quantity: qty,
          unit: 'unit',
          originalMessage: input,
        );
        final followUpResult = await _actionRouter.route(followUp);
        if (followUpResult.success) {
          _pendingSaleProduct = null;
        }
        return _CommandResult(success: followUpResult.success, message: followUpResult.message);
      }
    }

    final command = _commandInterpreter.interpretCommand(input);
    // ignore: avoid_print
    print('Parsed command: $command');
    if (command != null && command.intent == 'sale' && command.needsQuantity && command.product != null) {
      _pendingSaleProduct = command.product;
    } else if (command != null && command.intent != 'sale') {
      _pendingSaleProduct = null;
    }
    final routed = await _actionRouter.route(command);
    if (routed.success) {
      _pendingSaleProduct = null;
    }
    return _CommandResult(
      success: routed.success,
      message: routed.message,
    );
  }

  int? _extractQuantity(String input) {
    final normalized = input.trim().toLowerCase();
    final direct = int.tryParse(normalized);
    if (direct != null) return direct;

    final firstNumber = RegExp(r'\b(\d+)\b').firstMatch(normalized);
    if (firstNumber != null) {
      return int.tryParse(firstNumber.group(1) ?? '');
    }

    const words = <String, int>{
      'one': 1,
      'ek': 1,
      'two': 2,
      'do': 2,
      'three': 3,
      'teen': 3,
      'four': 4,
      'char': 4,
      'chaar': 4,
      'five': 5,
      'panch': 5,
      'paanch': 5,
      'six': 6,
      'chhe': 6,
      'cheh': 6,
      'seven': 7,
      'saat': 7,
      'eight': 8,
      'aath': 8,
      'nine': 9,
      'nau': 9,
      'ten': 10,
      'das': 10,
    };

    for (final entry in words.entries) {
      if (RegExp('\\b${entry.key}\\b').hasMatch(normalized)) {
        return entry.value;
      }
    }
    return null;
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

class _CommandResult {
  _CommandResult({required this.success, required this.message});

  final bool success;
  final String message;
}
