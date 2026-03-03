import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_recognition_result.dart';

import '../models/message_model.dart';
import '../services/voice_service.dart';

class ChatProvider extends ChangeNotifier {
  ChatProvider({required VoiceService voiceService}) : _voiceService = voiceService {
    _seedMessages();
  }

  final VoiceService _voiceService;
  final List<MessageModel> _messages = [];
  bool _isListening = false;

  List<MessageModel> get messages => List.unmodifiable(_messages);
  bool get isListening => _isListening;

  Future<void> initVoice() async {
    await _voiceService.initialize();
  }

  void sendUserMessage(String text) {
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
    _simulateBotReply(trimmed);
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

  Future<void> _simulateBotReply(String userText) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));

    String reply;
    MessageType type = MessageType.normal;
    final lower = userText.toLowerCase();

    if (lower.contains('chini') && lower.contains('add')) {
      reply = 'Added: 10kg Sugar\nCurrent Stock: 45kg\nPrice: ₹42/kg';
      type = MessageType.success;
    } else if (lower.contains('bechi') || lower.contains('sold')) {
      reply = 'Sale Recorded: ₹84\nMode: Cash\nRemaining Stock: 43kg';
      type = MessageType.success;
    } else {
      reply = 'Done. I saved this business update.';
      type = MessageType.system;
    }

    _messages.add(
      MessageModel(
        id: _id(),
        sender: MessageSender.bot,
        messageText: reply,
        timestamp: DateTime.now(),
        messageType: type,
      ),
    );
    notifyListeners();
  }

  void _seedMessages() {
    _messages.addAll([
      MessageModel(
        id: '1',
        sender: MessageSender.user,
        messageText: '10kg Chini add kardo',
        timestamp: DateTime.now().subtract(const Duration(minutes: 5)),
      ),
      MessageModel(
        id: '2',
        sender: MessageSender.bot,
        messageText: 'Added: 10kg Sugar\nCurrent Stock: 45kg\nPrice: ₹42/kg',
        timestamp: DateTime.now().subtract(const Duration(minutes: 4)),
        messageType: MessageType.success,
      ),
      MessageModel(
        id: '3',
        sender: MessageSender.user,
        messageText: '2kg Chini bechi cash mein',
        timestamp: DateTime.now().subtract(const Duration(minutes: 3)),
      ),
      MessageModel(
        id: '4',
        sender: MessageSender.bot,
        messageText: 'Sale Recorded: ₹84\nMode: Cash\nRemaining Stock: 43kg',
        timestamp: DateTime.now().subtract(const Duration(minutes: 2)),
        messageType: MessageType.success,
      ),
    ]);
  }

  String _id() => DateTime.now().microsecondsSinceEpoch.toString();
}
