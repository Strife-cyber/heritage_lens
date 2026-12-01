import 'package:material_ui/material_ui.dart';

enum FontFamily {
  alike('Alike'),
  inriaSerif('Inria Serif');

  final String font;
  const FontFamily(this.font);
}

class AppTheme {
  static const Color grey = Color(0xFF909090);

  static ThemeData light = ThemeData(
    scaffoldBackgroundColor: Colors.white,
    // material_ui dims less than the Material the design was made with.
    dialogTheme: const DialogThemeData(barrierColor: Colors.black54),
    primaryColor: Colors.black,

    colorScheme: const ColorScheme.light(
      primary: Colors.black,
      secondary: Colors.black,
      surface: Colors.white,
      onSurface: Colors.black,
    ),

    textTheme: TextTheme(
      headlineLarge: TextStyle(
        fontFamily: FontFamily.alike.font,
        fontSize: 32,
        fontWeight: FontWeight.w600,
        color: Colors.black,
      ),

      headlineMedium: TextStyle(
        fontFamily: FontFamily.alike.font,
        fontSize: 26,
        fontWeight: FontWeight.w600,
        color: Colors.black,
      ),

      headlineSmall: TextStyle(
        fontFamily: FontFamily.alike.font,
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: Colors.black,
      ),

      bodyLarge: TextStyle(
        fontFamily: FontFamily.inriaSerif.font,
        fontSize: 18,
        fontWeight: FontWeight.w400,
        color: Colors.black,
      ),

      bodyMedium: TextStyle(
        fontFamily: FontFamily.inriaSerif.font,
        fontSize: 16,
        fontWeight: FontWeight.w400,
        color: Colors.black,
      ),

      bodySmall: TextStyle(
        fontFamily: FontFamily.inriaSerif.font,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: AppTheme.grey,
      ),

      labelLarge: TextStyle(
        fontFamily: FontFamily.inriaSerif.font,
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 22),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: TextStyle(
          fontFamily: FontFamily.inriaSerif.font,
          fontWeight: FontWeight.w700,
          fontSize: 16,
        ),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFF0F0F0),
      hintStyle: TextStyle(color: grey, fontFamily: FontFamily.inriaSerif.font),
      labelStyle: TextStyle(color: Colors.black, fontFamily: FontFamily.inriaSerif.font),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    ),
  );
}
