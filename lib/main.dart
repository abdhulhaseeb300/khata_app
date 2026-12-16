import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'Database/model.dart';
import 'Provider/language.dart';
import 'Provider/ledger.dart';
import 'views/login_screen.dart'; // <-- Make sure to import your LoginScreen

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final database = AppDatabase();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LedgerProvider(database)),
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
      ],
      child: const ShopLedgerApp(),
    ),
  );
}

class ShopLedgerApp extends StatelessWidget {
  const ShopLedgerApp({super.key});

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Shop Ledger',
      locale: langProvider.locale,

      // Always run in light mode regardless of phone dark mode setting
      themeMode: ThemeMode.light,

      // Define Light Theme
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),

      // Changed from HomeScreen to LoginScreen as the entry point
      home: const LoginScreen(),
    );
  }
}