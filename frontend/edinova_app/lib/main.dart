/// main.dart
/// ----------
/// Entry point for Edinova AI Flutter application.
/// Sets up theme and launches the Resume Upload screen.

import 'package:flutter/material.dart';
import 'utils/app_theme.dart';
import 'screens/resume_screen.dart';

void main() {
  runApp(const EdinovaApp());
}

class EdinovaApp extends StatelessWidget {
  const EdinovaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Edinova AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: const ResumeScreen(),
    );
  }
}
