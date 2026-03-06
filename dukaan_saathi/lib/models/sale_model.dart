class SaleModel {
  SaleModel({
    required this.id,
    required this.shopId,
    required this.productId,
    required this.productName,
    required this.quantitySold,
    required this.sellingPrice,
    required this.totalAmount,
    required this.paymentMode,
    required this.saleDate,
    this.customerName,
  });

  final String id;
  final String shopId;
  final String productId;
  final String productName;
  final int quantitySold;
  final double sellingPrice;
  final double totalAmount;
  final String paymentMode;
  final DateTime saleDate;
  final String? customerName;

  // Backward-compatible aliases.
  String get userId => shopId;
  int get quantity => quantitySold;
  DateTime get timestamp => saleDate;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'shopId': shopId,
      'userId': shopId,
      'productId': productId,
      'productName': productName,
      'quantitySold': quantitySold,
      'quantity': quantitySold,
      'sellingPrice': sellingPrice,
      'price': sellingPrice,
      'totalAmount': totalAmount,
      'paymentMode': paymentMode,
      'customerName': customerName,
      'saleDate': saleDate.toIso8601String(),
      'timestamp': saleDate.toIso8601String(),
    };
  }

  factory SaleModel.fromMap(Map<String, dynamic> map) {
    final saleRaw = (map['saleDate'] ?? map['timestamp']) as String?;
    return SaleModel(
      id: map['id'] as String,
      shopId: (map['shopId'] ?? map['userId'] ?? '') as String,
      productId: (map['productId'] ?? '') as String,
      productName: (map['productName'] as String?) ?? '',
      quantitySold: ((map['quantitySold'] ?? map['quantity']) as num?)?.toInt() ?? 0,
      sellingPrice: (map['sellingPrice'] as num?)?.toDouble() ?? 0,
      totalAmount: (map['totalAmount'] as num?)?.toDouble() ?? 0,
      paymentMode: (map['paymentMode'] as String?) ?? 'Cash',
      customerName: map['customerName'] as String?,
      saleDate: DateTime.tryParse(saleRaw ?? '') ?? DateTime.now(),
    );
  }
}
