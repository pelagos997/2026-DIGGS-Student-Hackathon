import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'screens/setup_screen.dart';

void main() {
  runApp(const ProviderScope(child: SaximeterApp()));
}

class SaximeterApp extends StatelessWidget {
  const SaximeterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pile Stroke Log',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.light, // Setup screen uses light theme
        ),
        useMaterial3: true,
      ),
      home: const SetupScreen(),
    );
  }
}
