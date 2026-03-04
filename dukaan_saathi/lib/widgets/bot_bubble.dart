import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/message_model.dart';
import '../theme/app_theme.dart';

class BotBubble extends StatelessWidget {
  const BotBubble({super.key, required this.message});

  final MessageModel message;

  @override
  Widget build(BuildContext context) {
    final textColor = switch (message.messageType) {
      MessageType.success => AppColors.accent,
      MessageType.system => Colors.amberAccent,
      MessageType.error => Colors.redAccent,
      MessageType.normal => AppColors.textPrimary,
    };

    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 310),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
          decoration: const BoxDecoration(
            color: AppColors.botBubble,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
              bottomRight: Radius.circular(16),
              bottomLeft: Radius.circular(4),
            ),
            boxShadow: [
              BoxShadow(color: Color(0x2A000000), blurRadius: 8, offset: Offset(0, 4)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message.messageText,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.35, color: textColor),
              ),
              const SizedBox(height: 6),
              Text(
                DateFormat('hh:mm a').format(message.timestamp),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
