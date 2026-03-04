import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/app_constants.dart';
import '../models/credit_model.dart';
import '../models/customer_model.dart';
import '../models/expense_model.dart';
import '../models/product_model.dart';
import '../models/sale_model.dart';
import '../utils/date_utils.dart';

class SaleDraft {
  SaleDraft({
    required this.userId,
    required this.productId,
    required this.quantity,
    required this.totalAmount,
    required this.paymentMode,
  });

  final String userId;
  final String productId;
  final int quantity;
  final double totalAmount;
  final String paymentMode;
}

class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _users => _db.collection(AppConstants.users);
  CollectionReference<Map<String, dynamic>> get _products => _db.collection(AppConstants.products);
  CollectionReference<Map<String, dynamic>> get _sales => _db.collection(AppConstants.sales);
  CollectionReference<Map<String, dynamic>> get _expenses => _db.collection(AppConstants.expenses);
  CollectionReference<Map<String, dynamic>> get _customers => _db.collection(AppConstants.customers);
  CollectionReference<Map<String, dynamic>> get _credits => _db.collection(AppConstants.credits);

  String resolveUserId() => _auth.currentUser?.uid ?? AppConstants.fallbackUserId;

  Future<void> addProduct(ProductModel product) async {
    await _products.doc(product.id).set(product.toMap());
  }

  Future<void> addStockAtomic({
    required String productId,
    required int quantityToAdd,
  }) async {
    await _db.runTransaction((txn) async {
      final productRef = _products.doc(productId);
      final snapshot = await txn.get(productRef);
      if (!snapshot.exists) {
        throw Exception('Product not found');
      }
      final product = ProductModel.fromMap(snapshot.data()!);
      final next = product.stockQuantity + quantityToAdd;
      txn.update(productRef, {'stockQuantity': next});
    });
  }

  Future<void> recordSaleWithInventory(SaleDraft draft) async {
    await _db.runTransaction((txn) async {
      final productRef = _products.doc(draft.productId);
      final saleRef = _sales.doc();

      final productSnap = await txn.get(productRef);
      if (!productSnap.exists) {
        throw Exception('Product not found');
      }

      final product = ProductModel.fromMap(productSnap.data()!);
      if (product.stockQuantity < draft.quantity) {
        throw Exception('Insufficient stock');
      }

      final newStock = product.stockQuantity - draft.quantity;
      txn.update(productRef, {'stockQuantity': newStock});

      final sale = SaleModel(
        id: saleRef.id,
        userId: draft.userId,
        productId: draft.productId,
        quantity: draft.quantity,
        totalAmount: draft.totalAmount,
        paymentMode: draft.paymentMode,
        timestamp: DateTime.now(),
      );
      txn.set(saleRef, sale.toMap());
    });
  }

  Future<void> addExpense(ExpenseModel expense) async {
    await _expenses.doc(expense.id).set(expense.toMap());
  }

  Future<void> addOrUpdateCustomer(CustomerModel customer) async {
    await _customers.doc(customer.id).set(customer.toMap());
  }

  Future<CustomerModel?> findCustomerByName({
    required String userId,
    required String name,
  }) async {
    final snapshot = await _customers
        .where('userId', isEqualTo: userId)
        .where('name', isEqualTo: name)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;
    return CustomerModel.fromMap(snapshot.docs.first.data());
  }

  Future<void> addCreditAndUpdateDue({
    required CreditModel credit,
    required CustomerModel customer,
  }) async {
    await _db.runTransaction((txn) async {
      final customerRef = _customers.doc(customer.id);
      final customerSnap = await txn.get(customerRef);
      if (!customerSnap.exists) {
        txn.set(customerRef, customer.toMap());
      }

      final currentDue = customerSnap.exists
          ? (customerSnap.data()!['totalDue'] as num?)?.toDouble() ?? 0.0
          : customer.totalDue;
      txn.set(_credits.doc(credit.id), credit.toMap());
      txn.set(customerRef, {
        ...customer.toMap(),
        'totalDue': currentDue + credit.amount,
      });
    });
  }

  Stream<List<ProductModel>> streamProducts(String userId) {
    return _products
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) => snap.docs.map((e) => ProductModel.fromMap(e.data())).toList());
  }

  Stream<List<SaleModel>> streamSales(String userId) {
    return _sales
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) => snap.docs.map((e) => SaleModel.fromMap(e.data())).toList());
  }

  Stream<List<ExpenseModel>> streamExpenses(String userId) {
    return _expenses
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) => snap.docs.map((e) => ExpenseModel.fromMap(e.data())).toList());
  }

  Stream<List<CustomerModel>> streamCustomers(String userId) {
    return _customers
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) => snap.docs.map((e) => CustomerModel.fromMap(e.data())).toList());
  }

  Stream<List<CreditModel>> streamCredits(String userId) {
    return _credits
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) => snap.docs.map((e) => CreditModel.fromMap(e.data())).toList());
  }

  Future<double> fetchTodaySales(String userId) async {
    final start = startOfToday().toIso8601String();
    final snapshot = await _sales
        .where('userId', isEqualTo: userId)
        .where('timestamp', isGreaterThanOrEqualTo: start)
        .get();
    return snapshot.docs.fold<double>(
      0,
      (runningTotal, doc) =>
          runningTotal + ((doc.data()['totalAmount'] as num?)?.toDouble() ?? 0),
    );
  }

  Future<double> fetchTodayExpenses(String userId) async {
    final start = startOfToday().toIso8601String();
    final snapshot = await _expenses
        .where('userId', isEqualTo: userId)
        .where('timestamp', isGreaterThanOrEqualTo: start)
        .get();
    return snapshot.docs.fold<double>(
      0,
      (runningTotal, doc) =>
          runningTotal + ((doc.data()['amount'] as num?)?.toDouble() ?? 0),
    );
  }

  Future<double> fetchPendingUdhar(String userId) async {
    final snapshot = await _credits
        .where('userId', isEqualTo: userId)
        .where('paidStatus', isEqualTo: false)
        .get();
    return snapshot.docs.fold<double>(
      0,
      (runningTotal, doc) =>
          runningTotal + ((doc.data()['amount'] as num?)?.toDouble() ?? 0),
    );
  }

  Future<List<ProductModel>> fetchLowStockItems(String userId) async {
    final snapshot = await _products.where('userId', isEqualTo: userId).get();
    return snapshot.docs
        .map((e) => ProductModel.fromMap(e.data()))
        .where((item) => item.stockQuantity <= item.lowStockThreshold)
        .toList();
  }

  Future<void> upsertUser(Map<String, dynamic> payload) async {
    final userId = resolveUserId();
    await _users.doc(userId).set(payload, SetOptions(merge: true));
  }
}
