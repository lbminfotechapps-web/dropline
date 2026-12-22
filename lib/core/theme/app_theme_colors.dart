import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:flutter/material.dart';

class AppThemeColors {
  const AppThemeColors({required this.isWhite});

  final bool isWhite;

  // BACKGROUND
  Color get background =>
      isWhite ? WhiteAppTheme.background : AppColors.background;

  Color get scaffoldBackground => background;

  // SURFACE
  Color get surface => isWhite ? WhiteAppTheme.surface : AppColors.surface;

  Color get cardBackground =>
      isWhite ? WhiteAppTheme.background : AppColors.cardBackground;

  Color get inputBackground =>
      isWhite ? WhiteAppTheme.surface : AppColors.inputBackground;

  // BORDERS
  Color get border => isWhite ? WhiteAppTheme.border : AppColors.border;

  Color get cardBorder => border;
  Color get inputBorder => border;
  Color get divider => border;
  Color get inputFocusedBorder => primary;

  // PRIMARY
  Color get primary => isWhite ? WhiteAppTheme.accent : AppColors.primary;

  Color get primarySoft =>
      isWhite ? WhiteAppTheme.selected : AppColors.primarySoft;

  Color get primaryBorder =>
      isWhite ? WhiteAppTheme.accent : AppColors.primaryBorder;

  Color get primaryText => isWhite ? Colors.white : AppColors.primaryText;

  // TEXT
  Color get textPrimary =>
      isWhite ? WhiteAppTheme.foreground : AppColors.textPrimary;

  Color get textSecondary =>
      isWhite ? WhiteAppTheme.muted : AppColors.textSecondary;

  Color get hintText => isWhite ? WhiteAppTheme.muted : AppColors.hintText;

  Color get textMuted => textSecondary;

  // ICONS
  Color get iconColor => isWhite ? WhiteAppTheme.accent : AppColors.iconColor;

  Color get iconPrimary => iconColor;
  Color get iconSecondary => textSecondary;

  // BUTTONS
  Color get buttonPrimary => primary;
  Color get buttonSecondary => surface;
  Color get buttonText => primaryText;
  Color get buttonBorder => border;

  Color get disabledButton =>
      isWhite ? const Color(0xFFDCE3E9) : AppColors.disabledButton;

  Color get disabledText => textSecondary;

  // STATUS
  Color get success => AppColors.success;
  Color get error => AppColors.error;
  Color get warning => AppColors.warning;
  Color get info => AppColors.info;

  // BOTTOM SHEET
  Color get sheetBackground => surface;
  Color get sheetHandle => textSecondary;
  Color get selectedDate => primary;

  // LINK
  Color get link => isWhite ? WhiteAppTheme.link : AppColors.primary;

  // COMMON
  Color get white => Colors.white;
  Color get black => Colors.black;
  Color get transparent => Colors.transparent;
  Color get shadow => AppColors.shadow;

  // GRADIENTS
  LinearGradient get backgroundGradient => isWhite
      ? const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [WhiteAppTheme.background, WhiteAppTheme.background],
        )
      : AppColors.backgroundGradient;

  LinearGradient get buttonGradient => LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [buttonPrimary, buttonPrimary],
  );
}
