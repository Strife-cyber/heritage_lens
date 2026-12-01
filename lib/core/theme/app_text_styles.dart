import 'package:heritage_lens/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class AppText {
  AppText._();

  static const Color _primaryColor = Colors.black;
  static const Color _secondaryColor = Color(0xFF909090);
  static const Color _inverseColor = Colors.white;

  static TextStyle titleXL({
    Color color = _primaryColor,
    FontWeight weight = FontWeight.w400,
    double? height,
  }) => TextStyle(
    fontFamily: FontFamily.alike.font,
    fontSize: 32,
    fontWeight: weight,
    color: color,
    height: height,
  );

  static TextStyle titleL({
    Color color = _primaryColor,
    FontWeight weight = FontWeight.w600,
    double? height,
  }) => TextStyle(
    fontFamily: FontFamily.alike.font,
    fontSize: 26,
    fontWeight: weight,
    color: color,
    height: height,
  );

  static TextStyle titleM({
    Color color = _primaryColor,
    FontWeight weight = FontWeight.w600,
    double? height,
  }) => TextStyle(
    fontFamily: FontFamily.inriaSerif.font,
    fontSize: 24,
    fontWeight: weight,
    color: color,
    height: height,
  );

  static TextStyle bodyL({
    Color color = _primaryColor,
    FontWeight weight = FontWeight.w400,
    double? height = 1.4, // Légère hauteur de ligne pour la lisibilité
  }) => TextStyle(
    fontFamily: FontFamily.inriaSerif.font,
    fontSize: 18,
    fontWeight: weight,
    color: color,
    height: height,
  );

  static TextStyle bodyM({
    Color color = _primaryColor,
    FontWeight weight = FontWeight.w400,
    double? height,
  }) => TextStyle(
    fontFamily: FontFamily.inriaSerif.font,
    fontSize: 16,
    fontWeight: weight,
    color: color,
    height: height,
  );

  static TextStyle bodyMG({
    Color color = _secondaryColor,
    FontWeight weight = FontWeight.w400,
    double? height,
  }) => TextStyle(
    fontFamily: FontFamily.inriaSerif.font,
    fontSize: 16,
    fontWeight: weight,
    color: color,
    height: height,
  );

  static TextStyle bodyMW({
    Color color = _inverseColor,
    FontWeight weight = FontWeight.w400,
    double? height,
  }) => TextStyle(
    fontFamily: FontFamily.inriaSerif.font,
    fontSize: 16,
    fontWeight: weight,
    color: color,
    height: height,
  );

  static TextStyle bodyS({
    Color color = _primaryColor,
    FontWeight weight = FontWeight.w600,
    double? height,
  }) => TextStyle(
    fontFamily: FontFamily.inriaSerif.font,
    fontSize: 12,
    fontWeight: weight,
    color: color,
    height: height,
  );

  static TextStyle bodySNB({
    Color color = _primaryColor,
    FontWeight weight = FontWeight.w400,
    double? height,
  }) => TextStyle(
    fontFamily: FontFamily.inriaSerif.font,
    fontSize: 12,
    fontWeight: weight,
    color: color,
    height: height,
  );

  static TextStyle bodySW({
    Color color = _inverseColor,
    FontWeight weight = FontWeight.w600,
    double? height,
  }) => TextStyle(
    fontFamily: FontFamily.inriaSerif.font,
    fontSize: 12,
    fontWeight: weight,
    color: color,
    height: height,
  );

  static TextStyle button({Color color = _inverseColor, double? height}) => TextStyle(
    fontFamily: FontFamily.inriaSerif.font,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: color,
    height: height,
  );

  static TextStyle emphasis({double size = 16, Color color = _primaryColor, double? height}) =>
      TextStyle(
        fontFamily: FontFamily.inriaSerif.font,
        fontWeight: FontWeight.w700,
        fontSize: size,
        color: color,
        height: height,
      );
}
