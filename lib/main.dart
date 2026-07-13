import 'package:flutter/material.dart';

import 'screens/loading_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HenStrollApp());
}

class HenStrollApp extends StatelessWidget {
  const HenStrollApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hen Stroll',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'sans-serif',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFF6B21A),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFF87CEEB),
      ),
      home: const LoadingScreen(),
    );
  }
}
