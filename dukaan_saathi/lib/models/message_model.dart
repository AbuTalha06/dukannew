enum MessageSender { user, bot }

enum MessageType { normal, system, success, error }

class MessageModel {
  MessageModel({
    required this.id,
    required this.sender,
    required this.messageText,
    required this.timestamp,
    this.messageType = MessageType.normal,
  });

  final String id;
  final MessageSender sender;
  final String messageText;
  final DateTime timestamp;
  final MessageType messageType;
}
