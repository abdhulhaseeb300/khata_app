import 'package:flutter/material.dart';

/// Central color scheme for the Khata app.
/// Change the values here and every screen using AppColors updates.
class AppColors {
  static const Color due = Color(0xFFC62828);   // customer owes money
  static const Color clear = Color(0xFF16A34A); // nothing owed
  AppColors._(); // prevent instantiation

  // ---- Brand colors (green) ----
  static const Color primaryDark = Color(0xFF064E3B);
  static const Color primary = Color(0xFF0B7A5A);
  static const Color primaryLight = Color(0xFF34D399);

  // ---- Surfaces ----
  static const Color background = Color(0xFFF4F7F5);
  static const Color card = Colors.white;

  // ---- Text ----
  static const Color textDark = Color(0xFF064E3B);
  static Color textMuted = Colors.grey.shade600;
  static Color textHint = Colors.grey.shade500;

  // ---- Status ----
  static const Color error = Color(0xFFEF5350); // Equivalent to Material Red 400, compile-time const

  // ---- Gradients ----
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryDark, primary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}