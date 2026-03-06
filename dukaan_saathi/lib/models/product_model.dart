class ProductModel {
  ProductModel({
    required this.id,
    required this.shopId,
    required this.name,
    required this.category,
    required this.buyingPrice,
    required this.sellingPrice,
    required this.quantity,
    required this.lowStockThreshold,
    this.barcode,
    this.imageUrl,
    required this.addedDate,
  });

  final String id;
  final String shopId;
  final String name;
  final String category;
  final double buyingPrice;
  final double sellingPrice;
  final int quantity;
  final int lowStockThreshold;
  final String? barcode;
  final String? imageUrl;
  final DateTime addedDate;

  // Backward-compatible aliases for existing code paths.
  String get userId => shopId;
  double get price => sellingPrice;
  int get stockQuantity => quantity;
  DateTime get createdAt => addedDate;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'shopId': shopId,
      'userId': shopId,
      'name': name,
      'category': category,
      'buyingPrice': buyingPrice,
      'sellingPrice': sellingPrice,
      'quantity': quantity,
      'price': sellingPrice,
      'stockQuantity': quantity,
      'lowStockThreshold': lowStockThreshold,
      'barcode': barcode,
      'imageUrl': imageUrl,
      'addedDate': addedDate.toIso8601String(),
      'createdAt': addedDate.toIso8601String(),
    };
  }

  factory ProductModel.fromMap(Map<String, dynamic> map) {
    final quantity = ((map['quantity'] ?? map['stockQuantity']) as num?)?.toInt() ?? 0;
    final sellingPrice = ((map['sellingPrice'] ?? map['price']) as num?)?.toDouble() ?? 0;
    final addedRaw = (map['addedDate'] ?? map['createdAt']) as String?;
    return ProductModel(
      id: map['id'] as String,
      shopId: (map['shopId'] ?? map['userId'] ?? '') as String,
      name: (map['name'] ?? '') as String,
      category: (map['category'] ?? 'General') as String,
      buyingPrice: (map['buyingPrice'] as num?)?.toDouble() ?? sellingPrice,
      sellingPrice: sellingPrice,
      quantity: quantity,
      lowStockThreshold: (map['lowStockThreshold'] as num?)?.toInt() ?? 5,
      barcode: map['barcode'] as String?,
      imageUrl: map['imageUrl'] as String?,
      addedDate: DateTime.tryParse(addedRaw ?? '') ?? DateTime.now(),
    );
  }
}
