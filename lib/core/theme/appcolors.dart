import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color clockInConfirmationBackground = Color(0xFFF0E7D6);
  static const Color clockInConfirmationAction = Color(0xFF207A43);

  // MAIN BACKGROUND
  static const Color background = Color(0xFF09283A);
  static const Color scaffoldBackground = background;

  // SURFACE / CARD / INPUT
  static const Color surface = Color(0xFF0D3046);
  static const Color cardBackground = Color(0xFF0C2D43);
  static const Color inputBackground = Color(0xFF0B2C42);

  // BORDERS / DIVIDERS
  static const Color border = Color(0xFF28516B);
  static const Color cardBorder = border;
  static const Color inputBorder = border;
  static const Color inputFocusedBorder = primary;
  static const Color divider = border;

  // PRIMARY THEME
  static const Color primary = Color(0xFF92C5FF);
  static const Color primarySoft = Color(0xFFE4F0FF);
  static const Color primaryBorder = Color(0xFF6C9FD4);
  static const Color primaryText = Color(0xFF102442);

  // TEXT
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF93B5CC);
  static const Color hintText = Color(0xFF779CB5);
  static const Color textMuted = textSecondary;

  // ICONS
  static const Color iconColor = Color(0xFF86C9F2);
  static const Color iconPrimary = iconColor;
  static const Color iconSecondary = textSecondary;

  // BUTTONS
  static const Color buttonPrimary = primary;
  static const Color buttonSecondary = surface;
  static const Color buttonText = primaryText;
  static const Color buttonBorder = border;
  static const Color disabledButton = Color(0xFF355B73);
  static const Color disabledText = textSecondary;

  // STATUS
  static const Color success = Color(0xFF48B28A);
  static const Color error = Color(0xFFFF6B6B);
  static const Color warning = Color(0xFFFFC46B);
  static const Color info = Color(0xFF81B5E8);

  // GRADIENTS
  static const Color gradientTop = Color(0xFF123D5B);
  static const Color gradientBottom = background;

  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [gradientTop, gradientBottom],
  );

  static const LinearGradient buttonGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [primary, primary],
  );

  // BOTTOM SHEET / DATE PICKER
  static const Color sheetBackground = surface;
  static const Color sheetHandle = textSecondary;
  static const Color selectedDate = primary;

  // COMMON
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color transparent = Colors.transparent;
  static const Color shadow = Color(0x33000000);

  static const Color certificateBackgroundTop = Color(0xFF8192A8);
  static const Color certificateBackgroundBottom = Color(0xFF53657B);
  static const Color certificateSurface = Color(0xFF586B82);
  static const Color certificateBorder = Color(0xFF9AABBF);
  static const Color certificatePrimary = primary;
  static const Color certificateTextPrimary = Color(0xFFF7F9FF);
  static const Color certificateTextSecondary = Color(0xFFD3DBE8);
  static const Color certificateIcon = Color(0xFFDCE6F1);
  static const Color certificateButtonText = Color(0xFF0B2535);
}
