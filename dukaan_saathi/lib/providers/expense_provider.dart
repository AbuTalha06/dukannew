import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/expense_model.dart';
import '../services/firestore_service.dart';
import '../utils/app_logger.dart';

class ExpenseProvider extends ChangeNotifier {
  ExpenseProvider({required FirestoreService firestoreService})
      : _firestoreService = firestoreService;

  final FirestoreService _firestoreService;
  StreamSubscription<List<ExpenseModel>>? _sub;

  List<ExpenseModel> _expenses = [];
  String? _error;

  List<ExpenseModel> get expenses => List.unmodifiable(_expenses);
  String? get error => _error;

  void getExpenses() {
    _sub?.cancel();
    final userId = _firestoreService.resolveUserId();
    _sub = _firestoreService.streamExpenses(userId).listen(
      (data) {
        _expenses = data;
        _error = null;
        notifyListeners();
      },
      onError: (err) {
        _error = err.toString();
        notifyListeners();
      },
    );
  }

  Future<bool> recordExpense({
    required String category,
    required double amount,
  }) async {
    try {
      final expense = ExpenseModel(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        userId: _firestoreService.resolveUserId(),
        category: category,
        amount: amount,
        timestamp: DateTime.now(),
      );
      await _firestoreService.addExpense(expense);
      AppLogger.log('Expense recorded: $amount');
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
