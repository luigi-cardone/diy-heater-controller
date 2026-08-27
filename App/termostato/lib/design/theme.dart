import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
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
  static final TextStyle huge = TextStyle(
    fontFamily: 'SN Pro',
    fontSize: 48.sp,
    fontWeight: FontWeight.w400,
    height: 1.0,
    letterSpacing: 0,
    color: AppColors.black,
  );

  static final TextStyle title = TextStyle(
    fontFamily: 'SN Pro',
    fontSize: 32.sp,
    fontWeight: FontWeight.w400,
    height: 1.0,
    letterSpacing: 0,
    color: AppColors.black,
  );

  static final TextStyle labelRegular = TextStyle(
    fontFamily: 'SN Pro',
    fontSize: 24.sp,
    fontWeight: FontWeight.w400,
    height: 1.0,
    letterSpacing: 0,
    color: AppColors.black,
  );

  static final TextStyle mediumBold = TextStyle(
    fontFamily: 'SN Pro',
    fontSize: 20.sp,
    fontWeight: FontWeight.w500,
    height: 1.0,
    letterSpacing: 0,
    color: AppColors.black,
  );

  static final TextStyle bigMedium = TextStyle(
    fontFamily: 'SN Pro',
    fontSize: 38.sp,
    fontWeight: FontWeight.w500,
    height: 1.0,
    letterSpacing: 0,
    color: AppColors.black,
  );

  static final TextStyle smallBold = TextStyle(
    fontFamily: 'SN Pro',
    fontSize: 16.sp,
    fontWeight: FontWeight.w600,
    height: 1.0,
    letterSpacing: 0,
    color: AppColors.black,
  );

  static final TextStyle smallRegular = TextStyle(
    fontFamily: 'SN Pro',
    fontSize: 16.sp,
    fontWeight: FontWeight.w400,
    height: 1.0,
    letterSpacing: 0,
    color: AppColors.black,
  );
}

class AppTheme {
  static ThemeData get theme => ThemeData(
    scaffoldBackgroundColor: AppColors.white,
    textTheme: TextTheme(
      bodyMedium: AppTextStyles.smallRegular,
      titleLarge: AppTextStyles.title,
      headlineMedium: AppTextStyles.bigMedium,
    ),
  );
}
