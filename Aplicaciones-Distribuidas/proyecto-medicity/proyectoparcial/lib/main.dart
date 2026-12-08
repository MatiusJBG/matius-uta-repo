import 'package:flutter/material.dart';
import 'config/theme.dart';
import 'screens/home_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MedicityApp());
}

class MedicityApp extends StatelessWidget {
  const MedicityApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Medicity - Sistema Hospitalario Distribuido',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const HomeShell(),
    );
  }
}
