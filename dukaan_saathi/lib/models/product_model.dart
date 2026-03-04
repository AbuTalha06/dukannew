class ProductModel {
  ProductModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.price,
    required this.stockQuantity,
    required this.lowStockThreshold,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String name;
  final double price;
  final int stockQuantity;
  final int lowStockThreshold;
  final DateTime createdAt;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'name': name,
      'price': price,
      'stockQuantity': stockQuantity,
      'lowStockThreshold': lowStockThreshold,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory ProductModel.fromMap(Map<String, dynamic> map) {
    return ProductModel(
      id: map['id'] as String,
      userId: map['userId'] as String,
      name: map['name'] as String,
      price: (map['price'] as num).toDouble(),
      stockQuantity: (map['stockQuantity'] as num).toInt(),
      lowStockThreshold: (map['lowStockThreshold'] as num).toInt(),
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}
