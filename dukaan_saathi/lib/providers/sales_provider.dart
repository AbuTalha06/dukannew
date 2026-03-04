import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/sale_model.dart';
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

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
