class CreditModel {
  CreditModel({
    required this.id,
    required this.userId,
    required this.customerId,
    required this.amount,
    required this.date,
    required this.paidStatus,
  });

  final String id;
  final String userId;
  final String customerId;
  final double amount;
  final DateTime date;
  final bool paidStatus;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'customerId': customerId,
      'amount': amount,
      'date': date.toIso8601String(),
      'paidStatus': paidStatus,
    };
  }

  factory CreditModel.fromMap(Map<String, dynamic> map) {
    return CreditModel(
      id: map['id'] as String,
      userId: map['userId'] as String,
      customerId: map['customerId'] as String,
      amount: (map['amount'] as num).toDouble(),
      date: DateTime.parse(map['date'] as String),
      paidStatus: map['paidStatus'] as bool,
    );
  }
}
