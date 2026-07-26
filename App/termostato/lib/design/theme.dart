import 'package:flutter/material.dart';

class AppColors {
  static const Color white = Color(0xFFFFFCF2);
  static const Color black = Color(0xFF252525);
  static const Color red = Color(0xFFEB2F06);
  static const Color redLight = Color(0xFFFF7675);
  static const Color grey = Color(0xFF9C9C9C);
  static const Color yellow = Color(0xFFFDCB6E);
  static const Color yellowLight = Color(0xFFFFEAA7);
}

class AppTextStyles {
  static const TextStyle huge = TextStyle(
    fontFamily: 'SN Pro',
    fontSize: 48,
    fontWeight: FontWeight.w400,
    height: 1.0,
    letterSpacing: 0,
    color: AppColors.black,
  );

  static const TextStyle title = TextStyle(
    fontFamily: 'SN Pro',
    fontSize: 32,
    fontWeight: FontWeight.w400,
    height: 1.0,
    letterSpacing: 0,
    color: AppColors.black,
  );

  static const TextStyle labelRegular = TextStyle(
    fontFamily: 'SN Pro',
    fontSize: 24,
    fontWeight: FontWeight.w400,
    height: 1.0,
    letterSpacing: 0,
    color: AppColors.black,
  );

  static const TextStyle mediumBold = TextStyle(
    fontFamily: 'SN Pro',
    fontSize: 20,
    fontWeight: FontWeight.w500,
    height: 1.0,
    letterSpacing: 0,
    color: AppColors.black,
  );

  static const TextStyle bigMedium = TextStyle(
    fontFamily: 'SN Pro',
    fontSize: 38,
    fontWeight: FontWeight.w500,
    height: 1.0,
    letterSpacing: 0,
    color: AppColors.black,
  );

  static const TextStyle smallBold = TextStyle(
    fontFamily: 'SN Pro',
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.0,
    letterSpacing: 0,
    color: AppColors.black,
  );

  static const TextStyle smallRegular = TextStyle(
    fontFamily: 'SN Pro',
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.0,
    letterSpacing: 0,
    color: AppColors.black,
  );
}

class AppTheme {
  static final ThemeData theme = ThemeData(
    scaffoldBackgroundColor: AppColors.white,
    textTheme: const TextTheme(
      bodyMedium: AppTextStyles.smallRegular,
      titleLarge: AppTextStyles.title,
      headlineMedium: AppTextStyles.bigMedium,
    ),
  );
}
