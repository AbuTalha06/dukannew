import 'package:flutter/foundation.dart';

import '../models/product_model.dart';
import '../services/firestore_service.dart';

class DashboardProvider extends ChangeNotifier {
  DashboardProvider({required FirestoreService firestoreService})
      : _firestoreService = firestoreService;

  final FirestoreService _firestoreService;

  double todaySales = 0;
  double todayExpenses = 0;
  double todayProfit = 0;
  double pendingUdhar = 0;
  List<ProductModel> lowStockItems = [];
  String? error;

  Future<void> refresh() async {
    try {
      final userId = _firestoreService.resolveUserId();
      todaySales = await _firestoreService.fetchTodaySales(userId);
      todayExpenses = await _firestoreService.fetchTodayExpenses(userId);
      todayProfit = todaySales - todayExpenses;
      pendingUdhar = await _firestoreService.fetchPendingUdhar(userId);
      lowStockItems = await _firestoreService.fetchLowStockItems(userId);
      error = null;
      notifyListeners();
    } catch (e) {
      error = 'Something went wrong. Please try again.';
      notifyListeners();
    }
  }
}
