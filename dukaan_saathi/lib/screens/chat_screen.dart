import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/message_model.dart';
import '../providers/chat_provider.dart';
import '../providers/dashboard_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/bot_bubble.dart';
import '../widgets/input_bar.dart';
import '../widgets/user_bubble.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ChatProvider>().init();
      _scrollToBottom();
    });
  }

  Future<void> _send(ChatProvider provider) async {
    final text = _controller.text;
    if (text.trim().isEmpty) return;
    await provider.sendUserMessage(text);
    _controller.clear();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ChatProvider>(
      builder: (context, provider, _) {
        _scrollToBottom();

        return Scaffold(
          resizeToAvoidBottomInset: true,
          appBar: AppBar(
            toolbarHeight: 72,
            titleSpacing: 10,
            title: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.botBubble,
                    border: Border.all(color: AppColors.accent, width: 1.2),
                  ),
                  child: const Text(
                    'DS',
                    style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 10),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Dukaan Saathi 🤖', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
                    SizedBox(height: 2),
                    Text(
                      'Business Account',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                    ),
                  ],
                ),
              ],
            ),
          ),
          body: Container(
            decoration: const BoxDecoration(gradient: AppTheme.pageGradient),
            child: Column(
              children: [
                Consumer<DashboardProvider>(
                  builder: (_, dashboard, __) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                      child: Text(
                        'Today Sales ₹${dashboard.todaySales.toStringAsFixed(0)} • Profit ₹${dashboard.todayProfit.toStringAsFixed(0)} • Udhar ₹${dashboard.pendingUdhar.toStringAsFixed(0)}',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                    );
                  },
                ),
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                    itemCount: provider.messages.length,
                    itemBuilder: (context, index) {
                      final message = provider.messages[index];
                      final isUser = message.sender == MessageSender.user;
                      return TweenAnimationBuilder<double>(
                        key: ValueKey(message.id),
                        tween: Tween(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 220),
                        builder: (context, value, child) => Opacity(opacity: value, child: child),
                        child: isUser ? UserBubble(message: message) : BotBubble(message: message),
                      );
                    },
                  ),
                ),
                InputBar(
                  controller: _controller,
                  onSend: () => _send(provider),
                  onMic: provider.toggleVoice,
                  isListening: provider.isListening,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
