import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/app_constants.dart';

class SaleActionResult {
  SaleActionResult({required this.success, required this.message});

  final bool success;
  final String message;
}

class SalesService {
  SalesService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  String get _userId => _auth.currentUser?.uid ?? AppConstants.fallbackUserId;

  Future<SaleActionResult> recordSale({
    required String productName,
    required int quantity,
    String unit = 'unit',
    String paymentMode = 'Cash',
  }) async {
    final normalizedProduct = productName.trim().toLowerCase();

    try {
      // ignore: avoid_print
      print('User input product for sale: $productName');

      final snapshot = await _firestore
          .collection(AppConstants.products)
          .where('userId', isEqualTo: _userId)
          .get();

      final matchedDoc = snapshot.docs.where((doc) {
        final name = (doc.data()['name'] as String? ?? '').trim().toLowerCase();
        return name == normalizedProduct;
      }).cast<QueryDocumentSnapshot<Map<String, dynamic>>?>().firstWhere(
            (doc) => doc != null,
            orElse: () => null,
          );

      DocumentReference<Map<String, dynamic>> productRef;
      Map<String, dynamic> productData;

      if (matchedDoc == null) {
        // Auto-create product with minimum stock to support AI-first command flow.
        final createdRef = _firestore.collection(AppConstants.products).doc();
        await createdRef.set({
          'id': createdRef.id,
          'shopId': _userId,
          'userId': _userId,
          'name': productName.trim(),
          'category': 'General',
          'buyingPrice': 0.0,
          'sellingPrice': 1.0,
          'quantity': quantity,
          'stockQuantity': quantity,
          'price': 1.0,
          'lowStockThreshold': 5,
          'addedDate': DateTime.now().toIso8601String(),
          'createdAt': DateTime.now().toIso8601String(),
        });
        final createdSnap = await createdRef.get();
        if (!createdSnap.exists) {
          return SaleActionResult(
            success: false,
            message: "Product '$productName' not found in inventory",
          );
        }
        productRef = createdRef;
        productData = createdSnap.data() ?? {};
      } else {
        productRef = matchedDoc.reference;
        productData = matchedDoc.data();
      }

      return await _firestore.runTransaction((transaction) async {
        final productSnap = await transaction.get(productRef);
        final stockBefore = ((productSnap.data()?['quantity'] ?? productSnap.data()?['stockQuantity']) as num?)
                ?.toInt() ??
            0;

        // ignore: avoid_print
        print('Product found: $productName');
        // ignore: avoid_print
        print('Stock before: $stockBefore');

        if (stockBefore < quantity) {
          return SaleActionResult(
            success: false,
            message: 'Not enough stock available',
          );
        }

        final newStock = stockBefore - quantity;
        transaction.update(productRef, {
          'quantity': newStock,
          'stockQuantity': newStock,
        });

        final sellingPrice = ((productSnap.data()?['sellingPrice'] ?? productSnap.data()?['price']) as num?)
                ?.toDouble() ??
            0;
        final totalAmount = sellingPrice * quantity;

        final saleRef = _firestore.collection(AppConstants.sales).doc();
        transaction.set(saleRef, {
          'id': saleRef.id,
          'shopId': _userId,
          'userId': _userId,
          'productId': productRef.id,
          'productName': productData['name'] ?? productName,
          'quantitySold': quantity,
          'quantity': quantity,
          'sellingPrice': sellingPrice,
          'price': sellingPrice,
          'totalAmount': totalAmount,
          'paymentMode': paymentMode,
          'saleDate': DateTime.now().toIso8601String(),
          'timestamp': DateTime.now().toIso8601String(),
          'unit': unit,
        });

        // ignore: avoid_print
        print('Stock after: $newStock');
        // ignore: avoid_print
        print('Sale recorded: $totalAmount');

        return SaleActionResult(
          success: true,
          message: 'Sale recorded: $quantity${unit == 'unit' ? '' : unit} ${productName.toLowerCase()} sold',
        );
      });
    } catch (_) {
      return SaleActionResult(
        success: false,
        message: 'Something went wrong. Please try again.',
      );
    }
  }
}
