class ExpenseModel {
  ExpenseModel({
    required this.id,
    required this.userId,
    required this.category,
    required this.amount,
    required this.timestamp,
  });

  final String id;
  final String userId;
  final String category;
  final double amount;
  final DateTime timestamp;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'category': category,
      'amount': amount,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory ExpenseModel.fromMap(Map<String, dynamic> map) {
    return ExpenseModel(
      id: map['id'] as String,
      userId: map['userId'] as String,
      category: map['category'] as String,
      amount: (map['amount'] as num).toDouble(),
      timestamp: DateTime.parse(map['timestamp'] as String),
    );
  }
}
