import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/product_model.dart';
import '../services/firestore_service.dart';
import '../utils/app_logger.dart';

class ProductProvider extends ChangeNotifier {
  ProductProvider({required FirestoreService firestoreService})
      : _firestoreService = firestoreService;

  final FirestoreService _firestoreService;
  StreamSubscription<List<ProductModel>>? _sub;

  List<ProductModel> _products = [];
  String? _error;

  List<ProductModel> get products => List.unmodifiable(_products);
  String? get error => _error;

  void getProducts() {
    _sub?.cancel();
    final userId = _firestoreService.resolveUserId();
    _sub = _firestoreService.streamProducts(userId).listen(
      (data) {
        _products = data;
        _error = null;
        notifyListeners();
      },
      onError: (err) {
        _error = err.toString();
        notifyListeners();
      },
    );
  }

  ProductModel? findByName(String productName) {
    try {
      return _products.firstWhere(
        (product) => product.name.toLowerCase() == productName.toLowerCase(),
      );
    } catch (_) {
      return null;
    }
  }

  Future<bool> addProduct({
    required String name,
    required double price,
    required int stockQuantity,
    int lowStockThreshold = 5,
  }) async {
    try {
      final userId = _firestoreService.resolveUserId();
      final product = ProductModel(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        userId: userId,
        name: name,
        price: price,
        stockQuantity: stockQuantity,
        lowStockThreshold: lowStockThreshold,
        createdAt: DateTime.now(),
      );
      await _firestoreService.addProduct(product);
      AppLogger.log('Product added: $name');
      _error = null;
      return true;
    } catch (e) {
      _error = 'Something went wrong. Please try again.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateStock({
    required String productId,
    required int quantityToAdd,
  }) async {
    try {
      await _firestoreService.addStockAtomic(
        productId: productId,
        quantityToAdd: quantityToAdd,
      );
      AppLogger.log('Stock updated: $quantityToAdd');
      _error = null;
      return true;
    } catch (e) {
      _error = 'Something went wrong. Please try again.';
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
