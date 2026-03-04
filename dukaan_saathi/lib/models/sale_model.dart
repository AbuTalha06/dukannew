class SaleModel {
  SaleModel({
    required this.id,
    required this.userId,
    required this.productId,
    required this.quantity,
    required this.totalAmount,
    required this.paymentMode,
    required this.timestamp,
  });

  final String id;
  final String userId;
  final String productId;
  final int quantity;
  final double totalAmount;
  final String paymentMode;
  final DateTime timestamp;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'productId': productId,
      'quantity': quantity,
      'totalAmount': totalAmount,
      'paymentMode': paymentMode,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory SaleModel.fromMap(Map<String, dynamic> map) {
    return SaleModel(
      id: map['id'] as String,
      userId: map['userId'] as String,
      productId: map['productId'] as String,
      quantity: (map['quantity'] as num).toInt(),
      totalAmount: (map['totalAmount'] as num).toDouble(),
      paymentMode: map['paymentMode'] as String,
      timestamp: DateTime.parse(map['timestamp'] as String),
    );
  }
}
