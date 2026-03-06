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
    required String category,
    required double buyingPrice,
    required double sellingPrice,
    required int quantity,
    String? barcode,
    String? imageUrl,
    int lowStockThreshold = 5,
  }) async {
    try {
      final cleanName = name.trim();
      if (cleanName.isEmpty) {
        _error = 'Product name cannot be empty';
        notifyListeners();
        return false;
      }
      if (buyingPrice < 0 || sellingPrice <= 0) {
        _error = 'Prices must be positive numbers';
        notifyListeners();
        return false;
      }
      if (sellingPrice < buyingPrice) {
        _error = 'Selling price must be greater than or equal to buying price';
        notifyListeners();
        return false;
      }
      if (quantity < 0) {
        _error = 'Quantity must be 0 or more';
        notifyListeners();
        return false;
      }

      final userId = _firestoreService.resolveUserId();
      final product = ProductModel(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        shopId: userId,
        name: cleanName,
        category: category.trim().isEmpty ? 'General' : category.trim(),
        buyingPrice: buyingPrice,
        sellingPrice: sellingPrice,
        quantity: quantity,
        lowStockThreshold: lowStockThreshold,
        barcode: barcode?.trim().isEmpty == true ? null : barcode?.trim(),
        imageUrl: imageUrl?.trim().isEmpty == true ? null : imageUrl?.trim(),
        addedDate: DateTime.now(),
      );
      await _firestoreService.addProduct(product);
      AppLogger.log('Product added: $cleanName');
      _error = null;
      return true;
    } catch (e) {
      _error = 'Something went wrong. Please try again.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateProduct(ProductModel product) async {
    try {
      await _firestoreService.updateProduct(product);
      _error = null;
      return true;
    } catch (_) {
      _error = 'Something went wrong. Please try again.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteProduct(String productId) async {
    try {
      await _firestoreService.deleteProduct(productId);
      _error = null;
      return true;
    } catch (_) {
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
