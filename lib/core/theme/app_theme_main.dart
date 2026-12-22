import 'package:dropline/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

import 'app_theme_colors.dart';
import 'app_text_styles.dart';


class AppTheme {
  AppTheme._();

  static final ThemeData blue = _buildTheme(
    isWhite: false,
  );

  static final ThemeData white = _buildTheme(
    isWhite: true,
  );

  static ThemeData _buildTheme({
    required bool isWhite,
  }) {
    final colors = AppThemeColors(
      isWhite: isWhite,
    );

    final brightness = isWhite
        ? Brightness.light
        : Brightness.dark;

    final colorScheme = ColorScheme.fromSeed(
      seedColor: colors.primary,
      brightness: brightness,
    ).copyWith(
      primary: colors.primary,
      onPrimary: colors.primaryText,
      surface: colors.surface,
      onSurface: colors.textPrimary,
      onSurfaceVariant: colors.textSecondary,
      outline: colors.border,
      error: colors.error,
    );

    final textTheme = AppTextStyles.buildTextTheme(
      primaryColor: colors.textPrimary,
      secondaryColor: colors.textSecondary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,

      // GLOBAL FONT
      fontFamily: AppTextStyles.fontFamily,
      textTheme: textTheme,

      // GLOBAL COLORS
      colorScheme: colorScheme,
      primaryColor: colors.primary,
      scaffoldBackgroundColor: colors.background,
      cardColor: colors.cardBackground,
      dividerColor: colors.divider,
      disabledColor: colors.disabledButton,
      hintColor: colors.hintText,

      // APP BAR
      appBarTheme: AppBarTheme(
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: IconThemeData(
          color: colors.iconPrimary,
        ),
      ),

      // ICON
      iconTheme: IconThemeData(
        color: colors.iconColor,
        size: 24,
      ),

      // CARD
      cardTheme: CardThemeData(
        color: colors.cardBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: colors.cardBorder,
          ),
        ),
      ),

      // ELEVATED BUTTON
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.buttonPrimary,
          foregroundColor: colors.buttonText,
          disabledBackgroundColor: colors.disabledButton,
          disabledForegroundColor: colors.disabledText,
          elevation: 0,
          minimumSize: const Size(0, 48),
          textStyle: AppTextStyles.buttonMedium.copyWith(
            color: null,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),

      // OUTLINED BUTTON
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.primary,
          minimumSize: const Size(0, 48),
          side: BorderSide(
            color: colors.border,
          ),
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),

      // TEXT BUTTON
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.primary,
          textStyle: textTheme.labelMedium,
        ),
      ),

      // TEXT FIELD
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.inputBackground,
        hintStyle: AppTextStyles.inputHint.copyWith(
          color: colors.hintText,
        ),
        labelStyle: AppTextStyles.inputLabel.copyWith(
          color: colors.textSecondary,
        ),
        errorStyle: AppTextStyles.inputError.copyWith(
          color: colors.error,
        ),
        prefixIconColor: colors.iconColor,
        suffixIconColor: colors.iconColor,

        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: colors.inputBorder,
          ),
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: colors.inputBorder,
          ),
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: colors.inputFocusedBorder,
            width: 1.5,
          ),
        ),

        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: colors.error,
          ),
        ),

        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: colors.error,
            width: 1.5,
          ),
        ),
      ),

      // DIVIDER
      dividerTheme: DividerThemeData(
        color: colors.divider,
        thickness: 1,
        space: 1,
      ),

      // BOTTOM SHEET
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.sheetBackground,
        modalBackgroundColor: colors.sheetBackground,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: colors.sheetHandle,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(20),
          ),
        ),
      ),

      // CHECKBOX
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith<Color?>(
          (states) {
            if (states.contains(WidgetState.disabled)) {
              return colors.disabledButton;
            }

            if (states.contains(WidgetState.selected)) {
              return colors.primary;
            }

            return Colors.transparent;
          },
        ),
        checkColor: WidgetStatePropertyAll(
          colors.primaryText,
        ),
        side: BorderSide(
          color: colors.border,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
        ),
      ),

      // CURSOR AND TEXT SELECTION
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: colors.primary,
        selectionColor: colors.primary.withValues(
          alpha: 0.25,
        ),
        selectionHandleColor: colors.primary,
      ),

      // EXISTING WHITE THEME SUPPORT
      extensions: [
        if (isWhite) const WhiteAppTheme(),
      ],
    );
  }
}