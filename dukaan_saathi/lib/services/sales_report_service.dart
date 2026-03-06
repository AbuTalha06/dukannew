import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import 'firestore_service.dart';
import '../utils/date_utils.dart';

class SalesReportService {
  SalesReportService({required FirestoreService firestoreService})
      : _firestoreService = firestoreService;

  final FirestoreService _firestoreService;

  Future<String> generateAndShareTodaySalesPdf() async {
    final userId = _firestoreService.resolveUserId();
    final totalSales = await _firestoreService.fetchTodaySales(userId);
    final totalExpenses = await _firestoreService.fetchTodayExpenses(userId);
    final profit = totalSales - totalExpenses;
    final pendingUdhar = await _firestoreService.fetchPendingUdhar(userId);

    final doc = pw.Document();
    final today = startOfToday();
    final dateLabel =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (_) => pw.Padding(
          padding: const pw.EdgeInsets.all(24),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Dukaan Saathi - Today Sales Report',
                style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 8),
              pw.Text('Date: $dateLabel'),
              pw.SizedBox(height: 20),
              pw.Text('Today Sales: INR ${totalSales.toStringAsFixed(2)}'),
              pw.SizedBox(height: 6),
              pw.Text('Today Expenses: INR ${totalExpenses.toStringAsFixed(2)}'),
              pw.SizedBox(height: 6),
              pw.Text('Profit: INR ${profit.toStringAsFixed(2)}'),
              pw.SizedBox(height: 6),
              pw.Text('Pending Udhar: INR ${pendingUdhar.toStringAsFixed(2)}'),
            ],
          ),
        ),
      ),
    );

    final tempDir = await getTemporaryDirectory();
    final path = '${tempDir.path}/dukaan_today_sales_$dateLabel.pdf';
    final file = File(path);
    await file.writeAsBytes(await doc.save());

    await Share.shareXFiles(
      [XFile(path)],
      text: 'Today sales report from Dukaan Saathi',
      subject: 'Today Sales Report - $dateLabel',
    );
    return path;
  }
}
