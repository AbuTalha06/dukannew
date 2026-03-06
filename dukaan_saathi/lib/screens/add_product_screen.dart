import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/product_provider.dart';
import '../theme/app_theme.dart';

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _categoryCtrl = TextEditingController(text: 'General');
  final _buyCtrl = TextEditingController();
  final _sellCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '0');
  final _barcodeCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _categoryCtrl.dispose();
    _buyCtrl.dispose();
    _sellCtrl.dispose();
    _qtyCtrl.dispose();
    _barcodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final provider = context.read<ProductProvider>();
    final ok = await provider.addProduct(
      name: _nameCtrl.text,
      category: _categoryCtrl.text,
      buyingPrice: double.parse(_buyCtrl.text.trim()),
      sellingPrice: double.parse(_sellCtrl.text.trim()),
      quantity: int.parse(_qtyCtrl.text.trim()),
      barcode: _barcodeCtrl.text.trim().isEmpty ? null : _barcodeCtrl.text.trim(),
    );

    if (!mounted) return;
    setState(() => _loading = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'Product added successfully' : (provider.error ?? 'Something went wrong. Please try again.')),
        backgroundColor: ok ? AppColors.accent : Colors.red,
      ),
    );

    if (ok) {
      _nameCtrl.clear();
      _buyCtrl.clear();
      _sellCtrl.clear();
      _qtyCtrl.text = '0';
      _barcodeCtrl.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Inventory')),
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.pageGradient),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                _field(
                  controller: _nameCtrl,
                  label: 'Product Name',
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Name cannot be empty' : null,
                ),
                const SizedBox(height: 12),
                _field(controller: _categoryCtrl, label: 'Category'),
                const SizedBox(height: 12),
                _field(
                  controller: _buyCtrl,
                  label: 'Buying Price (₹)',
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    final value = double.tryParse(v ?? '');
                    if (value == null || value < 0) return 'Enter valid buying price';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                _field(
                  controller: _sellCtrl,
                  label: 'Selling Price (₹)',
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    final sell = double.tryParse(v ?? '');
                    final buy = double.tryParse(_buyCtrl.text);
                    if (sell == null || sell <= 0) return 'Enter valid selling price';
                    if (buy != null && sell < buy) return 'Selling price must be >= buying price';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                _field(
                  controller: _qtyCtrl,
                  label: 'Quantity',
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    final qty = int.tryParse(v ?? '');
                    if (qty == null || qty < 0) return 'Quantity must be >= 0';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                _field(controller: _barcodeCtrl, label: 'Barcode / SKU (Optional)'),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Add Product'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
