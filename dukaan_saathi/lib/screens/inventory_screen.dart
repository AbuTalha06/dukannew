import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/product_model.dart';
import '../providers/product_provider.dart';
import '../providers/sales_provider.dart';
import 'product_history_screen.dart';
import '../theme/app_theme.dart';

enum StockFilter { all, inStock, lowStock, outOfStock }
enum SortBy { name, quantity, price, date }

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final _searchCtrl = TextEditingController();
  StockFilter _filter = StockFilter.all;
  SortBy _sortBy = SortBy.name;
  String _categoryFilter = 'All';
  int _visibleCount = 25;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductProvider>().getProducts();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _resetPagination() {
    setState(() {
      _visibleCount = 25;
    });
  }

  List<ProductModel> _apply(List<ProductModel> source) {
    var list = source.where((p) {
      final q = _searchCtrl.text.trim().toLowerCase();
      if (q.isNotEmpty && !p.name.toLowerCase().contains(q)) return false;
      if (_categoryFilter != 'All' && p.category != _categoryFilter) return false;
      switch (_filter) {
        case StockFilter.inStock:
          return p.quantity > p.lowStockThreshold;
        case StockFilter.lowStock:
          return p.quantity > 0 && p.quantity <= p.lowStockThreshold;
        case StockFilter.outOfStock:
          return p.quantity == 0;
        case StockFilter.all:
          return true;
      }
    }).toList();

    switch (_sortBy) {
      case SortBy.quantity:
        list.sort((a, b) => b.quantity.compareTo(a.quantity));
        break;
      case SortBy.price:
        list.sort((a, b) => b.sellingPrice.compareTo(a.sellingPrice));
        break;
      case SortBy.date:
        list.sort((a, b) => b.addedDate.compareTo(a.addedDate));
        break;
      case SortBy.name:
        list.sort((a, b) => a.name.compareTo(b.name));
        break;
    }
    return list;
  }

  Future<void> _quickSell(ProductModel product) async {
    final sales = context.read<SalesProvider>();
    final ok = await sales.recordSaleForProduct(
      product: product,
      quantitySold: 1,
      paymentMode: 'Cash',
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'Quick sale recorded for ${product.name}' : (sales.error ?? 'Sale failed')),
        backgroundColor: ok ? AppColors.accent : Colors.red,
      ),
    );
  }

  Future<void> _delete(ProductModel product) async {
    final ok = await context.read<ProductProvider>().deleteProduct(product.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'Deleted ${product.name}' : 'Failed to delete product'),
        backgroundColor: ok ? AppColors.accent : Colors.red,
      ),
    );
  }

  Future<void> _edit(ProductModel product) async {
    final nameCtrl = TextEditingController(text: product.name);
    final categoryCtrl = TextEditingController(text: product.category);
    final buyCtrl = TextEditingController(text: product.buyingPrice.toString());
    final sellCtrl = TextEditingController(text: product.sellingPrice.toString());
    final qtyCtrl = TextEditingController(text: product.quantity.toString());

    final updated = await showDialog<ProductModel>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit Product'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name')),
                TextField(controller: categoryCtrl, decoration: const InputDecoration(labelText: 'Category')),
                TextField(
                  controller: buyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Buying Price'),
                ),
                TextField(
                  controller: sellCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Selling Price'),
                ),
                TextField(
                  controller: qtyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Quantity'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                final buy = double.tryParse(buyCtrl.text.trim());
                final sell = double.tryParse(sellCtrl.text.trim());
                final qty = int.tryParse(qtyCtrl.text.trim());
                if (nameCtrl.text.trim().isEmpty || buy == null || sell == null || qty == null) {
                  return;
                }
                Navigator.pop(
                  context,
                  ProductModel(
                    id: product.id,
                    shopId: product.shopId,
                    name: nameCtrl.text.trim(),
                    category: categoryCtrl.text.trim().isEmpty ? 'General' : categoryCtrl.text.trim(),
                    buyingPrice: buy,
                    sellingPrice: sell,
                    quantity: qty,
                    lowStockThreshold: product.lowStockThreshold,
                    barcode: product.barcode,
                    imageUrl: product.imageUrl,
                    addedDate: product.addedDate,
                  ),
                );
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (updated == null) return;
    if (!mounted) return;
    final ok = await context.read<ProductProvider>().updateProduct(updated);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'Updated ${updated.name}' : 'Failed to update product'),
        backgroundColor: ok ? AppColors.accent : Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Show Inventory')),
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.pageGradient),
        child: RefreshIndicator(
          onRefresh: () async => context.read<ProductProvider>().getProducts(),
          child: Consumer<ProductProvider>(
            builder: (_, provider, __) {
              final filtered = _apply(provider.products);
              final visible = filtered.take(_visibleCount).toList();
              final hasMore = filtered.length > visible.length;
              final categories = <String>{
                'All',
                ...provider.products.map((e) => e.category).where((e) => e.trim().isNotEmpty),
              }.toList()
                ..sort();
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                children: [
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => _resetPagination(),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search product',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      _chip('All', _filter == StockFilter.all, () => setState(() => _filter = StockFilter.all)),
                      _chip('In Stock', _filter == StockFilter.inStock, () {
                        setState(() => _filter = StockFilter.inStock);
                        _resetPagination();
                      }),
                      _chip('Low Stock', _filter == StockFilter.lowStock, () {
                        setState(() => _filter = StockFilter.lowStock);
                        _resetPagination();
                      }),
                      _chip('Out', _filter == StockFilter.outOfStock, () {
                        setState(() => _filter = StockFilter.outOfStock);
                        _resetPagination();
                      }),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: categories
                        .map(
                          (category) => FilterChip(
                            selected: _categoryFilter == category,
                            onSelected: (_) {
                              setState(() => _categoryFilter = category);
                              _resetPagination();
                            },
                            label: Text(category),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<SortBy>(
                    initialValue: _sortBy,
                    decoration: const InputDecoration(labelText: 'Sort by'),
                    items: const [
                      DropdownMenuItem(value: SortBy.name, child: Text('Name')),
                      DropdownMenuItem(value: SortBy.quantity, child: Text('Quantity')),
                      DropdownMenuItem(value: SortBy.price, child: Text('Price')),
                      DropdownMenuItem(value: SortBy.date, child: Text('Date Added')),
                    ],
                    onChanged: (value) {
                      setState(() => _sortBy = value ?? SortBy.name);
                      _resetPagination();
                    },
                  ),
                  const SizedBox(height: 12),
                  if (filtered.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 80),
                      child: Center(child: Text('No products found')),
                    ),
                  ...visible.map((product) {
                    final low = product.quantity > 0 && product.quantity <= product.lowStockThreshold;
                    final out = product.quantity == 0;
                    return Card(
                      color: AppColors.botBubble,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    product.name,
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                                  ),
                                ),
                                if (out)
                                  const _Badge(label: 'Out of Stock', color: Colors.red)
                                else if (low)
                                  const _Badge(label: 'Low Stock', color: Colors.orange),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text('Category: ${product.category}'),
                            Text('Qty: ${product.quantity}'),
                            Text('Sell: ₹${product.sellingPrice.toStringAsFixed(2)}'),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                TextButton.icon(
                                  onPressed: out ? null : () => _quickSell(product),
                                  icon: const Icon(Icons.flash_on),
                                  label: const Text('Quick Sell'),
                                ),
                                const SizedBox(width: 8),
                                TextButton.icon(
                                  onPressed: () => _edit(product),
                                  icon: const Icon(Icons.edit_outlined),
                                  label: const Text('Edit'),
                                ),
                                const SizedBox(width: 8),
                                TextButton.icon(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => ProductHistoryScreen(product: product),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.history),
                                  label: const Text('History'),
                                ),
                                const SizedBox(width: 8),
                                TextButton.icon(
                                  onPressed: () => _delete(product),
                                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                                  label: const Text('Delete'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  if (hasMore)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Center(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            setState(() {
                              _visibleCount += 25;
                            });
                          },
                          icon: const Icon(Icons.expand_more),
                          label: Text('Load More (${filtered.length - visible.length} left)'),
                        ),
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

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return FilterChip(
      selected: selected,
      onSelected: (_) {
        onTap();
        _resetPagination();
      },
      label: Text(label),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(8)),
      child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}
