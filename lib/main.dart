// В Flutter 3.47+ material.dart перенесён в отдельный пакет material_ui,
// но по условию задания сторонние пакеты в pubspec.yaml не используются.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'home_screen.dart';

/// Точка входа в приложение «Трекер топлива».
void main() {
  runApp(const FuelTrackerApp());
}

/// Корневой виджет приложения со светлой темой Material 3.
class FuelTrackerApp extends StatelessWidget {
  const FuelTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Трекер топлива',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F7F8),
      ),
      home: const HomeScreen(),
    );
  }
}
