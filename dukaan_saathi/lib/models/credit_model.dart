class CreditModel {
  CreditModel({
    required this.id,
    required this.userId,
    required this.customerId,
    this.customer,
    required this.amount,
    required this.date,
    required this.paidStatus,
    this.status,
  });

  final String id;
  final String userId;
  final String customerId;
  final String? customer;
  final double amount;
  final DateTime date;
  final bool paidStatus;
  final String? status;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'customerId': customerId,
      'customer': customer,
      'amount': amount,
      'date': date.toIso8601String(),
      'timestamp': date.toIso8601String(),
      'paidStatus': paidStatus,
      'status': status ?? (paidStatus ? 'paid' : 'pending'),
    };
  }

  factory CreditModel.fromMap(Map<String, dynamic> map) {
    return CreditModel(
      id: map['id'] as String,
      userId: map['userId'] as String,
      customerId: map['customerId'] as String,
      customer: map['customer'] as String?,
      amount: (map['amount'] as num).toDouble(),
      date: DateTime.tryParse((map['date'] ?? map['timestamp']) as String? ?? '') ?? DateTime.now(),
      paidStatus: (map['paidStatus'] as bool?) ?? ((map['status'] as String?) != 'pending'),
      status: map['status'] as String?,
    );
  }
}
