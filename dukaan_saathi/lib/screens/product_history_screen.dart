import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/product_model.dart';
import '../providers/sales_provider.dart';
import '../theme/app_theme.dart';

class ProductHistoryScreen extends StatefulWidget {
  const ProductHistoryScreen({super.key, required this.product});

  final ProductModel product;

  @override
  State<ProductHistoryScreen> createState() => _ProductHistoryScreenState();
}

class _ProductHistoryScreenState extends State<ProductHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SalesProvider>().getSales();
    });
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    return Scaffold(
      appBar: AppBar(title: Text('${product.name} History')),
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.pageGradient),
        child: Consumer<SalesProvider>(
          builder: (_, salesProvider, __) {
            final entries = salesProvider.salesForProduct(product.id);
            final totalQty = entries.fold<int>(0, (sum, item) => sum + item.quantitySold);
            final totalAmount = entries.fold<double>(0, (sum, item) => sum + item.totalAmount);

            if (entries.isEmpty) {
              return const Center(child: Text('No sale history for this product'));
            }

            return ListView(
              padding: const EdgeInsets.all(12),
              children: [
                Card(
                  color: AppColors.botBubble,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total Sold: $totalQty'),
                        const SizedBox(height: 4),
                        Text('Total Revenue: ₹${totalAmount.toStringAsFixed(2)}'),
                        const SizedBox(height: 4),
                        Text('Transactions: ${entries.length}'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                ...entries.map((sale) {
                  return Card(
                    color: AppColors.botBubble,
                    child: ListTile(
                      title: Text('${sale.quantitySold} x ₹${sale.sellingPrice.toStringAsFixed(2)}'),
                      subtitle: Text('${sale.paymentMode} • ${sale.saleDate.toLocal()}'),
                      trailing: Text('₹${sale.totalAmount.toStringAsFixed(2)}'),
                    ),
                  );
                }),
              ],
            );
          },
        ),
      ),
    );
  }
}
