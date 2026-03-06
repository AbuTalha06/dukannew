import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/product_model.dart';
import '../providers/product_provider.dart';
import '../providers/sales_provider.dart';
import '../theme/app_theme.dart';

class SellInventoryScreen extends StatefulWidget {
  const SellInventoryScreen({super.key});

  @override
  State<SellInventoryScreen> createState() => _SellInventoryScreenState();
}

class _SellInventoryScreenState extends State<SellInventoryScreen> {
  ProductModel? _selected;
  final _qtyCtrl = TextEditingController();
  String _paymentMethod = 'Cash';
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductProvider>().getProducts();
    });
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    super.dispose();
  }

  double get _totalAmount {
    final qty = int.tryParse(_qtyCtrl.text) ?? 0;
    final price = _selected?.sellingPrice ?? 0;
    return qty * price;
  }

  Future<void> _recordSale() async {
    final product = _selected;
    final qty = int.tryParse(_qtyCtrl.text.trim());
    if (product == null) {
      _snack('Please select a product', false);
      return;
    }
    if (qty == null || qty <= 0) {
      _snack('Quantity to sell must be > 0', false);
      return;
    }
    if (qty > product.quantity) {
      _snack('Insufficient stock available', false);
      return;
    }

    setState(() => _loading = true);
    final provider = context.read<SalesProvider>();
    final ok = await provider.recordSaleForProduct(
      product: product,
      quantitySold: qty,
      paymentMode: _paymentMethod,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    _snack(ok ? 'Sale recorded. Remaining stock: ${product.quantity - qty}' : (provider.error ?? 'Sale failed'), ok);
    if (ok) {
      final receipt = _buildReceipt(
        product: product,
        quantity: qty,
        paymentMethod: _paymentMethod,
        totalAmount: _totalAmount,
      );
      await _showReceiptDialog(receipt);
      if (!mounted) return;
      _qtyCtrl.clear();
      context.read<ProductProvider>().getProducts();
      setState(() => _selected = null);
    }
  }

  String _buildReceipt({
    required ProductModel product,
    required int quantity,
    required String paymentMethod,
    required double totalAmount,
  }) {
    final now = DateTime.now();
    return '''
DukaanSaathi Receipt
-----------------------
Product: ${product.name}
Qty: $quantity
Rate: ₹${product.sellingPrice.toStringAsFixed(2)}
Total: ₹${totalAmount.toStringAsFixed(2)}
Payment: $paymentMethod
Time: ${now.toLocal()}
-----------------------
Thank you!
''';
  }

  Future<void> _showReceiptDialog(String receipt) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Sale Receipt'),
          content: SingleChildScrollView(
            child: Text(receipt),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
            FilledButton.icon(
              onPressed: () async {
                await Share.share(receipt, subject: 'DukaanSaathi Sale Receipt');
                if (context.mounted) Navigator.pop(context);
              },
              icon: const Icon(Icons.share),
              label: const Text('Share'),
            ),
          ],
        );
      },
    );
  }

  void _snack(String message, bool success) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? AppColors.accent : Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sell Inventory')),
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.pageGradient),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Consumer<ProductProvider>(
            builder: (_, productProvider, __) {
              final products = productProvider.products;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<ProductModel>(
                    initialValue: _selected,
                    isExpanded: true,
                    items: products
                        .map(
                          (p) => DropdownMenuItem(
                            value: p,
                            child: Text('${p.name} (${p.quantity} in stock)'),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() => _selected = value),
                    decoration: InputDecoration(
                      labelText: 'Select Product',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _qtyCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Quantity Sold',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _paymentMethod,
                    items: const [
                      DropdownMenuItem(value: 'Cash', child: Text('Cash')),
                      DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                      DropdownMenuItem(value: 'Card', child: Text('Card')),
                    ],
                    onChanged: (value) => setState(() => _paymentMethod = value ?? 'Cash'),
                    decoration: InputDecoration(
                      labelText: 'Payment Method',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Total Amount: ₹${_totalAmount.toStringAsFixed(2)}'),
                  if (_selected != null) ...[
                    const SizedBox(height: 8),
                    Text('Current Stock: ${_selected!.quantity}'),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _loading ? null : _recordSale,
                      child: _loading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Record Sale'),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
