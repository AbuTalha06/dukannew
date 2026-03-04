import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/chat_provider.dart';
import 'providers/customer_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/expense_provider.dart';
import 'providers/product_provider.dart';
import 'providers/sales_provider.dart';
import 'screens/chat_screen.dart';
import 'services/command_parser_service.dart';
import 'services/firestore_service.dart';
import 'services/voice_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Firebase may be configured later; app still boots with fallback behavior.
  }
  runApp(const DukaanSaathiApp());
}

class DukaanSaathiApp extends StatelessWidget {
  const DukaanSaathiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider(create: (_) => FirestoreService()),
        Provider(create: (_) => VoiceService()),
        Provider(create: (_) => CommandParserService()),
        ChangeNotifierProxyProvider<FirestoreService, ProductProvider>(
          create: (context) => ProductProvider(
            firestoreService: context.read<FirestoreService>(),
          ),
          update: (_, firestore, old) => old ?? ProductProvider(firestoreService: firestore),
        ),
        ChangeNotifierProxyProvider<FirestoreService, SalesProvider>(
          create: (context) => SalesProvider(
            firestoreService: context.read<FirestoreService>(),
          ),
          update: (_, firestore, old) => old ?? SalesProvider(firestoreService: firestore),
        ),
        ChangeNotifierProxyProvider<FirestoreService, ExpenseProvider>(
          create: (context) => ExpenseProvider(
            firestoreService: context.read<FirestoreService>(),
          ),
          update: (_, firestore, old) => old ?? ExpenseProvider(firestoreService: firestore),
        ),
        ChangeNotifierProxyProvider<FirestoreService, CustomerProvider>(
          create: (context) => CustomerProvider(
            firestoreService: context.read<FirestoreService>(),
          ),
          update: (_, firestore, old) => old ?? CustomerProvider(firestoreService: firestore),
        ),
        ChangeNotifierProxyProvider<FirestoreService, DashboardProvider>(
          create: (context) => DashboardProvider(
            firestoreService: context.read<FirestoreService>(),
          ),
          update: (_, firestore, old) => old ?? DashboardProvider(firestoreService: firestore),
        ),
        ChangeNotifierProvider(
          create: (context) => ChatProvider(
            voiceService: context.read<VoiceService>(),
            commandParser: context.read<CommandParserService>(),
            productProvider: context.read<ProductProvider>(),
            salesProvider: context.read<SalesProvider>(),
            expenseProvider: context.read<ExpenseProvider>(),
            customerProvider: context.read<CustomerProvider>(),
            dashboardProvider: context.read<DashboardProvider>(),
          ),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Dukaan Saathi',
        theme: AppTheme.darkTheme,
        home: const ChatScreen(),
      ),
    );
  }
}
