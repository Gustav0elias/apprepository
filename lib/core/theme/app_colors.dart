import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Primary
  static const Color primary = Color(0xFF1565C0);
  static const Color primaryLight = Color(0xFF5E92F3);
  static const Color primaryDark = Color(0xFF003C8F);

  // Signal quality
  static const Color signalExcellent = Color(0xFF4CAF50);
  static const Color signalGood = Color(0xFF8BC34A);
  static const Color signalFair = Color(0xFFFFC107);
  static const Color signalWeak = Color(0xFFFF9800);
  static const Color signalVeryWeak = Color(0xFFF44336);

  // Heatmap gradient
  static const List<Color> heatmapGradient = [
    Color(0xFFF44336), // Very weak (red)
    Color(0xFFFF9800), // Weak (orange)
    Color(0xFFFFC107), // Fair (yellow)
    Color(0xFF8BC34A), // Good (light green)
    Color(0xFF4CAF50), // Excellent (green)
  ];

  // Editor
  static const Color wallColor = Color(0xFF37474F);
  static const Color wallSelected = Color(0xFF1565C0);
  static const Color vertexColor = Color(0xFF0D47A1);
  static const Color vertexSelected = Color(0xFFFF5722);
  static const Color gridColor = Color(0xFFE0E0E0);
  static const Color calibrationPoint = Color(0xFFE91E63);
  static const Color measurementPoint = Color(0xFF9C27B0);

  // Surface
  static const Color background = Color(0xFFFAFAFA);
  static const Color surface = Colors.white;
  static const Color canvasBackground = Color(0xFFF5F5F5);
}
