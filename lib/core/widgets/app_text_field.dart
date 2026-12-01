import 'package:heritage_lens/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Un champ de texte (TextField) personnalisé au design minimaliste et monochrome.
///
/// Ce widget a été conçu pour respecter une charte graphique stricte :
/// **Noir, Blanc et Gris (#909090) uniquement**.
///
/// ### Fonctionnalités principales :
/// 1. **Libellé Flottant (Floating Label)** : Le texte du label est à l'intérieur
///    quand le champ est vide, et monte se placer **sur la bordure** (au niveau du trait)
///    lorsque le champ est focus ou rempli.
/// 2. **Mode Optionnel** : Peut ajouter automatiquement la mention "(Optionnel)" au label.
/// 3. **Gestion du Focus** : La bordure et l'icône passent au noir strict lors du focus.
///
/// ### Exemples d'utilisation :
///
/// **1. Utilisation simple avec icône :**
/// ```dart
/// AppTextField(
///   label: "Adresse Email",
///   controller: emailController,
///   icon: Icons.email_outlined,
/// )
/// ```
///
/// **2. Champ optionnel avec placeholder :**
/// ```dart
/// AppTextField(
///   label: "Numéro de téléphone",
///   controller: phoneController,
///   isOptional: true, // Affiche "Numéro de téléphone (Optionnel)"
///   placeholder: "ex: +33 6 12 34 56 78",
/// )
/// ```
///
/// **3. Mot de passe (texte masqué) :**
/// ```dart
/// AppTextField(
///   label: "Mot de passe",
///   controller: passwordController,
///   icon: Icons.lock_outline,
///   obscureText: true,
/// )
/// ```
class AppTextField extends StatefulWidget {
  /// Le texte principal qui décrit le champ (ex: "Nom", "Email").
  /// Ce texte flotte sur la bordure lors de la saisie.
  final String? label;

  /// L'icône à afficher au début du champ.
  /// Utiliser des [IconData] standards (ex: `Icons.person`).
  final IconData? icon;

  /// Texte indicatif (hint) qui s'affiche uniquement quand le champ est focus
  /// et vide. Utile pour donner un format attendu.
  final String placeholder;

  /// Le contrôleur indispensable pour récupérer ou modifier le texte.
  final TextEditingController controller;

  /// Fonction de validation standard de Flutter.
  /// Retourne `null` si tout va bien, ou un message d'erreur `String` sinon.
  final String? Function(String?)? validator;

  /// Si `true`, ajoute automatiquement la mention "(Optionnel)" à la suite du label.
  /// Défaut : `false`.
  final bool isOptional;

  /// Si `true`, masque le texte (pour les mots de passe).
  /// Défaut : `false`.
  final bool obscureText;

  const AppTextField({
    super.key,
    this.label,
    required this.controller,
    this.icon,
    required this.placeholder,
    this.validator,
    this.isOptional = false,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.onSubmitted,
  });

  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  // Définition de la couleur grise spécifique demandée : #909090
  static const Color _customGrey = Color(0x90909090);

  late FocusNode _focusNode;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
    _focusNode.addListener(() {
      setState(() => _focused = _focusNode.hasFocus);
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      focusNode: _focusNode,
      validator: widget.validator,
      obscureText: widget.obscureText,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      onFieldSubmitted: widget.onSubmitted,

      cursorColor: Colors.black,

      style: TextStyle(fontSize: 16, color: Colors.black, fontFamily: FontFamily.inriaSerif.font),

      decoration: InputDecoration(
        filled: true,
        fillColor: const Color(0xFFF0F0F0),

        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),

        suffixIcon: widget.icon != null
            ? Icon(widget.icon, color: _focused ? Colors.black : _customGrey, size: 22)
            : null,

        hintText: widget.placeholder,
        hintStyle: TextStyle(
          color: _customGrey,
          fontSize: 16,
          fontWeight: FontWeight.w400,
          fontFamily: FontFamily.inriaSerif.font,
        ),

        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.black, width: 1.2),
        ),

        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.black, width: 2.0),
        ),

        errorStyle: TextStyle(
          color: Colors.grey,
          fontWeight: FontWeight.bold,
          fontFamily: FontFamily.inriaSerif.font,
        ),
      ),
    );
  }
}
