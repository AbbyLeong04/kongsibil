import 'package:flutter/material.dart';

/// 设计文件第 3 页的颜色，全部集中在这里。
/// 其他文件只写 AppColors.primary，不直接写颜色代码。
class AppColors {
  static const primary = Color(0xFF0F766E);
  static const primaryContainer = Color(0xFFCCEDE6);
  static const onPrimaryContainer = Color(0xFF134E4A);

  static const secondary = Color(0xFFC2410C); // 共用空间（厕所、厨房）
  static const secondaryContainer = Color(0xFFFFEDD5);
  static const onSecondaryContainer = Color(0xFF7C2D12);

  static const error = Color(0xFFB3261E);
  static const errorContainer = Color(0xFFF9DEDC);
  static const onErrorContainer = Color(0xFF8C1D18);

  static const warningContainer = Color(0xFFFEF3C7); // "Checking" 标签
  static const onWarningContainer = Color(0xFF78350F);

  static const surface = Color(0xFFFAFAF7); // 画面背景
  static const navBar = Color(0xFFF1F2EF);
  static const ink = Color(0xFF14181F); // 主要文字
  static const inkMuted = Color(0xFF4B5563); // 次要文字
  static const outline = Color(0xFF9AA1A9);
  static const outlineVariant = Color(0xFFE3E5E8);
}

class AppTheme {
  static ThemeData get light {
    // 1. 颜色：先用主色生成一整套 Material 3 颜色，再把设计指定的颜色覆盖上去
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
    ).copyWith(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      primaryContainer: AppColors.primaryContainer,
      onPrimaryContainer: AppColors.onPrimaryContainer,
      secondary: AppColors.secondary,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.secondaryContainer,
      onSecondaryContainer: AppColors.onSecondaryContainer,
      error: AppColors.error,
      errorContainer: AppColors.errorContainer,
      onErrorContainer: AppColors.onErrorContainer,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.inkMuted,
      outline: AppColors.outline,
      outlineVariant: AppColors.outlineVariant,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: 'PlusJakartaSans', // 名称要和 pubspec.yaml 里的 family 一样
    );

    // 圆角在好几个地方重复使用，先存成变量
    final fieldRadius = BorderRadius.circular(8);
    const buttonText = TextStyle(
      fontFamily: 'PlusJakartaSans',
      fontSize: 15,
      fontWeight: FontWeight.w700,
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.surface,

      // 2. 字体：整个 app 换成 Plus Jakarta Sans
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.ink,
        displayColor: AppColors.ink,
      ),

      // 3. 顶部栏：和背景同色，滚动时也不变色
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),

      // 4. 输入框：白底、灰框，选中时变成 2px 主色框，出错时变红框
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: fieldRadius),
        enabledBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: const BorderSide(color: AppColors.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: const BorderSide(color: AppColors.error, width: 2),
        ),
      ),

      // 5. 按钮：高度 48（Material 规定的最小触控尺寸），胶囊形状
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: const StadiumBorder(),
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: const StadiumBorder(),
          textStyle: buttonText,
          side: const BorderSide(color: AppColors.outline),
        ),
      ),

      // 6. 卡片：白底、浅灰边框、圆角 16、没有阴影
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.outlineVariant),
        ),
      ),

      // 7. 底部导航栏：选中的那一项后面有浅绿色药丸
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: AppColors.navBar,
        indicatorColor: AppColors.primaryContainer,
      ),
    );
  }
}