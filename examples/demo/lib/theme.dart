import 'package:flutter/material.dart';

class AppSpacing {
  static const double gap = 8;
  static const gapBox = SizedBox(height: gap);
  static const cardPadding = EdgeInsets.symmetric(horizontal: 16, vertical: 12);

  AppSpacing._();
}

class AppColors {
  static const osPrimary = Color(0xFFE54B4D);
  static const osInk = Color(0xFF1F2328);
  static const osGrey700 = Color(0xFF57606A);
  static const osGrey600 = Color(0xFF6E7781);
  static const osGrey500 = Color(0xFF9AA2AC);
  static const osLightBackground = Color(0xFFF7F7F7);
  static const osCardBackground = Colors.white;
  static const osCardBorder = Color(0xFFE5E7EB);
  static const osControlBorder = Color(0xFFD5DAE1);
  static const osDivider = Color(0xFFECEEF2);
  static const osSwitchTrack = Color(0xFFD0D5DD);
  static const osNeutralBackground = Color(0xFFEEF0F3);
  static const osWarningBackground = Color(0xFFFFF9E6);
  static const osWarningBorder = Color(0xFFF2D68A);
  static const osWarningIcon = Color(0xFFB7791F);
  static const osWarningText = Color(0xFF6B4A12);
  static const osBackdrop = Color(0x8A000000);
  static const osLogBackground = Color(0xFF16181D);
  static const osLogHeader = Color(0xFF1E2128);
  static const osLogBorder = Color(0x14FFFFFF);
  static const osLogBadge = Color(0xFF2B303B);
  static const osLogMuted = Color(0xFF7E8594);
  static const osLogText = Color(0xFFD8DEE9);

  AppColors._();
}

class AppText {
  static const fontFamily = 'GoogleSansFlex';

  static const headline = TextStyle(fontSize: 20, fontWeight: FontWeight.w600);
  static const bodyLarge = TextStyle(fontSize: 16);
  static const bodyMedium = TextStyle(fontSize: 14);
  static const rowLabel = TextStyle(fontSize: 13, fontWeight: FontWeight.w500);
  static const button = TextStyle(fontSize: 13, fontWeight: FontWeight.w500);
  static const bodySmall = TextStyle(fontSize: 12);
  static const sectionHeader = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );

  AppText._();
}

final _controlFill = WidgetStateProperty.resolveWith(
  (states) =>
      states.contains(WidgetState.selected)
          ? AppColors.osPrimary
          : AppColors.osGrey600,
);

class AppTheme {
  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: AppText.fontFamily,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.osPrimary,
      ).copyWith(primary: AppColors.osPrimary, onSurface: AppColors.osInk),
    );
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.osControlBorder),
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.osLightBackground,
      textTheme: base.textTheme
          .copyWith(
            bodyLarge: AppText.bodyLarge,
            bodyMedium: AppText.bodyMedium,
            bodySmall: AppText.bodySmall,
          )
          .apply(
            fontFamily: AppText.fontFamily,
            bodyColor: AppColors.osInk,
            displayColor: AppColors.osInk,
          ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.osPrimary,
        foregroundColor: Colors.white,
        toolbarHeight: 48,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: AppColors.osCardBackground,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.osCardBorder),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.osDivider,
        thickness: 1,
        space: 17,
      ),
      switchTheme: SwitchThemeData(
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        trackColor: WidgetStateProperty.resolveWith((states) {
          final on = states.contains(WidgetState.selected);
          final color = on ? AppColors.osPrimary : AppColors.osSwitchTrack;
          return states.contains(WidgetState.disabled)
              ? color.withValues(alpha: 0.5)
              : color;
        }),
      ),
      radioTheme: RadioThemeData(fillColor: _controlFill),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected)
                  ? AppColors.osPrimary
                  : Colors.transparent,
        ),
        side: const BorderSide(color: AppColors.osGrey600, width: 2),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.osPrimary,
          disabledForegroundColor: AppColors.osGrey500,
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.osCardBackground,
        surfaceTintColor: Colors.transparent,
        barrierColor: AppColors.osBackdrop,
        // Top-anchored: a dialog that moves while open desyncs XCUITest frame
        // reporting from the rendered layout.
        alignment: Alignment.topCenter,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: AppText.headline.copyWith(
          fontFamily: AppText.fontFamily,
          color: AppColors.osInk,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.osInk,
        contentTextStyle: AppText.bodyMedium.copyWith(
          fontFamily: AppText.fontFamily,
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        behavior: SnackBarBehavior.floating,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: inputBorder,
        enabledBorder: inputBorder,
        disabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.osPrimary, width: 2),
        ),
        labelStyle: const TextStyle(color: AppColors.osGrey600),
        hintStyle: const TextStyle(color: AppColors.osGrey500),
        isDense: true,
        constraints: const BoxConstraints(minHeight: 44),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
      ),
    );
  }

  AppTheme._();
}

const Duration _toastDuration = Duration(seconds: 3);

extension AppSnackBar on BuildContext {
  void showSnackBar(String message) {
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: _toastDuration,
          dismissDirection: DismissDirection.horizontal,
        ),
      );
  }
}
