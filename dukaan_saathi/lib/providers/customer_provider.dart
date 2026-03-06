import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/credit_model.dart';
import '../models/customer_model.dart';
import '../services/firestore_service.dart';
import '../utils/app_logger.dart';

class CustomerProvider extends ChangeNotifier {
  CustomerProvider({required FirestoreService firestoreService})
      : _firestoreService = firestoreService;

  final FirestoreService _firestoreService;
  StreamSubscription<List<CustomerModel>>? _customerSub;
  StreamSubscription<List<CreditModel>>? _creditSub;

  List<CustomerModel> _customers = [];
  List<CreditModel> _credits = [];
  String? _error;

  List<CustomerModel> get customers => List.unmodifiable(_customers);
  List<CreditModel> get credits => List.unmodifiable(_credits);
  String? get error => _error;

  void getCustomers() {
    _customerSub?.cancel();
    _creditSub?.cancel();
    final userId = _firestoreService.resolveUserId();

    _customerSub = _firestoreService.streamCustomers(userId).listen(
      (data) {
        _customers = data;
        _error = null;
        notifyListeners();
      },
      onError: (err) {
        _error = err.toString();
        notifyListeners();
      },
    );

    _creditSub = _firestoreService.streamCredits(userId).listen(
      (data) {
        _credits = data;
        _error = null;
        notifyListeners();
      },
      onError: (err) {
        _error = err.toString();
        notifyListeners();
      },
    );
  }

  Future<bool> recordUdhar({
    required String customerName,
    required double amount,
    String phone = '',
  }) async {
    try {
      final userId = _firestoreService.resolveUserId();
      var customer = await _firestoreService.findCustomerByName(
        userId: userId,
        name: customerName,
      );

      customer ??= CustomerModel(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        userId: userId,
        name: customerName,
        phone: phone,
        totalDue: 0,
      );

      final credit = CreditModel(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        userId: userId,
        customerId: customer.id,
        customer: customerName,
        amount: amount,
        date: DateTime.now(),
        paidStatus: false,
        status: 'pending',
      );

      await _firestoreService.addCreditAndUpdateDue(
        credit: credit,
        customer: customer,
      );
      AppLogger.log('Udhar recorded: $amount');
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
    _customerSub?.cancel();
    _creditSub?.cancel();
    super.dispose();
  }
}
