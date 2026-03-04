class CustomerModel {
  CustomerModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.phone,
    required this.totalDue,
  });

  final String id;
  final String userId;
  final String name;
  final String phone;
  final double totalDue;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'name': name,
      'phone': phone,
      'totalDue': totalDue,
    };
  }

  factory CustomerModel.fromMap(Map<String, dynamic> map) {
    return CustomerModel(
      id: map['id'] as String,
      userId: map['userId'] as String,
      name: map['name'] as String,
      phone: map['phone'] as String,
      totalDue: (map['totalDue'] as num).toDouble(),
    );
  }
}
