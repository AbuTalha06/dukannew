import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/sale_model.dart';
import '../models/product_model.dart';
import '../services/firestore_service.dart';
import '../utils/app_logger.dart';

class SalesProvider extends ChangeNotifier {
  SalesProvider({required FirestoreService firestoreService})
      : _firestoreService = firestoreService;

  final FirestoreService _firestoreService;
  StreamSubscription<List<SaleModel>>? _sub;

  List<SaleModel> _sales = [];
  String? _error;

  List<SaleModel> get sales => List.unmodifiable(_sales);
  String? get error => _error;

  List<SaleModel> salesForProduct(String productId) {
    return _sales.where((sale) => sale.productId == productId).toList()
      ..sort((a, b) => b.saleDate.compareTo(a.saleDate));
  }

  void getSales() {
    _sub?.cancel();
    final userId = _firestoreService.resolveUserId();
    _sub = _firestoreService.streamSales(userId).listen(
      (data) {
        _sales = data;
        _error = null;
        notifyListeners();
      },
      onError: (err) {
        _error = err.toString();
        notifyListeners();
      },
    );
  }

  Future<bool> recordSale({
    required String productId,
    required int quantity,
    required double totalAmount,
    required String paymentMode,
  }) async {
    try {
      final userId = _firestoreService.resolveUserId();
      await _firestoreService.recordSaleWithInventory(
        SaleDraft(
          userId: userId,
          productId: productId,
          quantity: quantity,
          totalAmount: totalAmount,
          paymentMode: paymentMode,
        ),
      );
      AppLogger.log('Sale recorded: $totalAmount');
      _error = null;
      return true;
    } catch (e) {
      _error = 'Something went wrong. Please try again.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> recordSaleForProduct({
    required ProductModel product,
    required int quantitySold,
    required String paymentMode,
    String? customerName,
  }) async {
    try {
      if (quantitySold <= 0) {
        _error = 'Quantity to sell must be greater than 0';
        notifyListeners();
        return false;
      }
      if (quantitySold > product.quantity) {
        _error = 'Insufficient stock available';
        notifyListeners();
        return false;
      }
      final userId = _firestoreService.resolveUserId();
      final totalAmount = product.sellingPrice * quantitySold;
      await _firestoreService.recordSaleWithInventory(
        SaleDraft(
          userId: userId,
          productId: product.id,
          quantity: quantitySold,
          totalAmount: totalAmount,
          paymentMode: paymentMode,
        ),
      );
      AppLogger.log('Sale recorded: $totalAmount');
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
