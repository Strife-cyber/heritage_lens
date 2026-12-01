import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('fr'), Locale('en')];

  /// No description provided for @actionOk.
  ///
  /// In fr, this message translates to:
  /// **'Daccord'**
  String get actionOk;

  /// No description provided for @actionAgree.
  ///
  /// In fr, this message translates to:
  /// **'D\'accord'**
  String get actionAgree;

  /// No description provided for @actionCancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get actionCancel;

  /// No description provided for @actionSubmit.
  ///
  /// In fr, this message translates to:
  /// **'Soumettre'**
  String get actionSubmit;

  /// No description provided for @actionSend.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer'**
  String get actionSend;

  /// No description provided for @actionBack.
  ///
  /// In fr, this message translates to:
  /// **'Retour'**
  String get actionBack;

  /// No description provided for @actionClose.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get actionClose;

  /// No description provided for @orSeparator.
  ///
  /// In fr, this message translates to:
  /// **'ou'**
  String get orSeparator;

  /// No description provided for @googleButton.
  ///
  /// In fr, this message translates to:
  /// **'Connect with Google'**
  String get googleButton;

  /// No description provided for @loginTitle.
  ///
  /// In fr, this message translates to:
  /// **'Se Connecter'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Ravi de vous revoir, vous nous avez manqué'**
  String get loginSubtitle;

  /// No description provided for @emailLabel.
  ///
  /// In fr, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @emailHint.
  ///
  /// In fr, this message translates to:
  /// **'Entrez votre email...'**
  String get emailHint;

  /// No description provided for @passwordLabel.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe'**
  String get passwordLabel;

  /// No description provided for @passwordHint.
  ///
  /// In fr, this message translates to:
  /// **'Entrez votre mot de passe...'**
  String get passwordHint;

  /// No description provided for @noAccount.
  ///
  /// In fr, this message translates to:
  /// **'Vous n\'avez pas de compte ?'**
  String get noAccount;

  /// No description provided for @createAccountLink.
  ///
  /// In fr, this message translates to:
  /// **'Créer un compte'**
  String get createAccountLink;

  /// No description provided for @loginSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Connexion réussie'**
  String get loginSuccess;

  /// No description provided for @registerTitle.
  ///
  /// In fr, this message translates to:
  /// **'Créer un Compte'**
  String get registerTitle;

  /// No description provided for @registerSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Dites nous en plus sur vous'**
  String get registerSubtitle;

  /// No description provided for @usernameLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nom d\'utilisateur'**
  String get usernameLabel;

  /// No description provided for @usernameHint.
  ///
  /// In fr, this message translates to:
  /// **'Entrez votre nom d\'utilisateur'**
  String get usernameHint;

  /// No description provided for @hasAccount.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez déja un compte ?'**
  String get hasAccount;

  /// No description provided for @signInLink.
  ///
  /// In fr, this message translates to:
  /// **' Se connecter'**
  String get signInLink;

  /// No description provided for @registerSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Creation de compte réussie'**
  String get registerSuccess;

  /// No description provided for @validationEmailRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez entrer une adresse e-mail'**
  String get validationEmailRequired;

  /// No description provided for @validationEmailInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Adresse e-mail invalide'**
  String get validationEmailInvalid;

  /// No description provided for @validationPasswordRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez entrer un mot de passe'**
  String get validationPasswordRequired;

  /// No description provided for @validationPasswordShort.
  ///
  /// In fr, this message translates to:
  /// **'Le mot de passe doit contenir au moins 8 caractères'**
  String get validationPasswordShort;

  /// No description provided for @validationUsernameRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez entrer un nom d\'utilisateur'**
  String get validationUsernameRequired;

  /// No description provided for @authGoogleCanceled.
  ///
  /// In fr, this message translates to:
  /// **'La connexion Google a été annulée.'**
  String get authGoogleCanceled;

  /// No description provided for @authGoogleFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de se connecter avec Google. Veuillez réessayer.'**
  String get authGoogleFailed;

  /// No description provided for @authUserDisabled.
  ///
  /// In fr, this message translates to:
  /// **'Ce compte a été désactivé'**
  String get authUserDisabled;

  /// No description provided for @authWrongCredentials.
  ///
  /// In fr, this message translates to:
  /// **'E-mail ou mot de passe incorrect'**
  String get authWrongCredentials;

  /// No description provided for @authEmailInUse.
  ///
  /// In fr, this message translates to:
  /// **'Cette adresse e-mail est déjà utilisée'**
  String get authEmailInUse;

  /// No description provided for @authWeakPassword.
  ///
  /// In fr, this message translates to:
  /// **'Le mot de passe est trop faible'**
  String get authWeakPassword;

  /// No description provided for @authNetwork.
  ///
  /// In fr, this message translates to:
  /// **'Aucune connexion internet'**
  String get authNetwork;

  /// No description provided for @authTooManyRequests.
  ///
  /// In fr, this message translates to:
  /// **'Trop de tentatives, réessayez plus tard'**
  String get authTooManyRequests;

  /// No description provided for @errorGeneric.
  ///
  /// In fr, this message translates to:
  /// **'Une erreur est survenue. Veuillez réessayer.'**
  String get errorGeneric;

  /// No description provided for @logoutTitle.
  ///
  /// In fr, this message translates to:
  /// **'Déconnexion'**
  String get logoutTitle;

  /// No description provided for @logoutMessage.
  ///
  /// In fr, this message translates to:
  /// **'Vous allez être déconnecté.'**
  String get logoutMessage;

  /// No description provided for @logoutSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Deconnexion réussie'**
  String get logoutSuccess;

  /// No description provided for @signInRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez vous connecter'**
  String get signInRequired;

  /// No description provided for @signInToComment.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez vous connecter pour commenter'**
  String get signInToComment;

  /// No description provided for @signInToLike.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez vous connecter pour liker'**
  String get signInToLike;

  /// No description provided for @appTagline.
  ///
  /// In fr, this message translates to:
  /// **'Histoire et culture à travers la RA'**
  String get appTagline;

  /// No description provided for @searchHint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un artéfact...'**
  String get searchHint;

  /// No description provided for @discoverHeading.
  ///
  /// In fr, this message translates to:
  /// **'Que cherchez-vous ?'**
  String get discoverHeading;

  /// No description provided for @categoryAll.
  ///
  /// In fr, this message translates to:
  /// **'Tous'**
  String get categoryAll;

  /// No description provided for @discoverEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun trésor trouvé'**
  String get discoverEmpty;

  /// No description provided for @discoverError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les artéfacts'**
  String get discoverError;

  /// No description provided for @artifactLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger l\'artéfact'**
  String get artifactLoadError;

  /// No description provided for @artifactNotFound.
  ///
  /// In fr, this message translates to:
  /// **'Artéfact introuvable'**
  String get artifactNotFound;

  /// No description provided for @description.
  ///
  /// In fr, this message translates to:
  /// **'Description'**
  String get description;

  /// No description provided for @viewInAr.
  ///
  /// In fr, this message translates to:
  /// **'Voir en RA'**
  String get viewInAr;

  /// No description provided for @favoriteAdded.
  ///
  /// In fr, this message translates to:
  /// **'Ajouté aux favoris'**
  String get favoriteAdded;

  /// No description provided for @favoriteRemoved.
  ///
  /// In fr, this message translates to:
  /// **'Retiré des favoris'**
  String get favoriteRemoved;

  /// No description provided for @favoriteError.
  ///
  /// In fr, this message translates to:
  /// **'Le favori n\'a pas pu être enregistré'**
  String get favoriteError;

  /// No description provided for @likeError.
  ///
  /// In fr, this message translates to:
  /// **'Le like n\'a pas pu être enregistré'**
  String get likeError;

  /// No description provided for @favoriteAction.
  ///
  /// In fr, this message translates to:
  /// **'Favori'**
  String get favoriteAction;

  /// No description provided for @likeAction.
  ///
  /// In fr, this message translates to:
  /// **'J’aime'**
  String get likeAction;

  /// No description provided for @expandModel.
  ///
  /// In fr, this message translates to:
  /// **'Agrandir le modèle'**
  String get expandModel;

  /// No description provided for @collapseModel.
  ///
  /// In fr, this message translates to:
  /// **'Réduire le modèle'**
  String get collapseModel;

  /// No description provided for @modelUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Modèle 3D indisponible'**
  String get modelUnavailable;

  /// No description provided for @commentsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Commentaires'**
  String get commentsTitle;

  /// No description provided for @commentHint.
  ///
  /// In fr, this message translates to:
  /// **'Écrivez un commentaire...'**
  String get commentHint;

  /// No description provided for @commentAdded.
  ///
  /// In fr, this message translates to:
  /// **'Commentaire ajouté'**
  String get commentAdded;

  /// No description provided for @commentSendError.
  ///
  /// In fr, this message translates to:
  /// **'Le commentaire n\'a pas pu être envoyé'**
  String get commentSendError;

  /// No description provided for @commentsLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Erreur lors du chargement des commentaires'**
  String get commentsLoadError;

  /// No description provided for @commentsEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Soyez le premier à commenter !'**
  String get commentsEmpty;

  /// No description provided for @anonymous.
  ///
  /// In fr, this message translates to:
  /// **'Anonyme'**
  String get anonymous;

  /// No description provided for @profileGreeting.
  ///
  /// In fr, this message translates to:
  /// **'Bonjour {name}'**
  String profileGreeting(String name);

  /// No description provided for @profileSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Alors, Qu’allons nous faire aujourd\'hui ?'**
  String get profileSubtitle;

  /// No description provided for @addModel.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un Modèle'**
  String get addModel;

  /// No description provided for @createSpace.
  ///
  /// In fr, this message translates to:
  /// **'Créer un Espace'**
  String get createSpace;

  /// No description provided for @statFavorites.
  ///
  /// In fr, this message translates to:
  /// **'Favoris'**
  String get statFavorites;

  /// No description provided for @statModels.
  ///
  /// In fr, this message translates to:
  /// **'Modèles'**
  String get statModels;

  /// No description provided for @profileEmptyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucun modèle trouvé'**
  String get profileEmptyTitle;

  /// No description provided for @profileEmptySubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez votre premier modèle'**
  String get profileEmptySubtitle;

  /// No description provided for @profileError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger le profil'**
  String get profileError;

  /// No description provided for @spacesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Espaces'**
  String get spacesTitle;

  /// No description provided for @spacesSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Rejoindre un espace partagé grace a un lien'**
  String get spacesSubtitle;

  /// No description provided for @spacesLinkLabel.
  ///
  /// In fr, this message translates to:
  /// **'Lien d\'invitation'**
  String get spacesLinkLabel;

  /// No description provided for @spacesLinkHint.
  ///
  /// In fr, this message translates to:
  /// **'Entrez le lien de l\'espace ...'**
  String get spacesLinkHint;

  /// No description provided for @spacesJoin.
  ///
  /// In fr, this message translates to:
  /// **'Rejoindre'**
  String get spacesJoin;

  /// No description provided for @spacesExplainerTitle.
  ///
  /// In fr, this message translates to:
  /// **'C\'est quoi un espace partagé ?'**
  String get spacesExplainerTitle;

  /// No description provided for @spacesExplainer.
  ///
  /// In fr, this message translates to:
  /// **'Grace a l’espace partagé, vous pouvez placer des artéfacts sur un emplacement, et les autres pourront le voir a partir de la cameraAR. Un bon lien devrait ressembler a ceci : \n\nHeritageLens/c2f1f0d8-8a5e-4a6d-9f0f-4d6e3a6a86f1 \n\nHeritageLens/a8b6e52d-1e4f-46c7-9b1b-7c9a41f8d9e2'**
  String get spacesExplainer;

  /// No description provided for @navHome.
  ///
  /// In fr, this message translates to:
  /// **'Accueil'**
  String get navHome;

  /// No description provided for @navSpaces.
  ///
  /// In fr, this message translates to:
  /// **'Espaces'**
  String get navSpaces;

  /// No description provided for @navProfile.
  ///
  /// In fr, this message translates to:
  /// **'Profil'**
  String get navProfile;

  /// No description provided for @pageNotFoundTitle.
  ///
  /// In fr, this message translates to:
  /// **'Page introuvable'**
  String get pageNotFoundTitle;

  /// No description provided for @pageNotFoundMessage.
  ///
  /// In fr, this message translates to:
  /// **'Cette page n\'existe pas ou a été déplacée'**
  String get pageNotFoundMessage;

  /// No description provided for @backHome.
  ///
  /// In fr, this message translates to:
  /// **'Retour à l\'accueil'**
  String get backHome;

  /// No description provided for @comingSoonTitle.
  ///
  /// In fr, this message translates to:
  /// **'C\'est Pour Bientôt !'**
  String get comingSoonTitle;

  /// No description provided for @comingSoonMessage.
  ///
  /// In fr, this message translates to:
  /// **'Cette partie n\'est pas encore prête mais nous faisons tout pour que ce soit le cas'**
  String get comingSoonMessage;

  /// No description provided for @arGreeting.
  ///
  /// In fr, this message translates to:
  /// **'Hey !'**
  String get arGreeting;

  /// No description provided for @arUnsupported.
  ///
  /// In fr, this message translates to:
  /// **'Votre appareil ne supporte pas notre module de réalité augmenté, donc Il y’a quelques étapes a suivre  pour  voir le modèle.'**
  String get arUnsupported;

  /// No description provided for @arInstructions.
  ///
  /// In fr, this message translates to:
  /// **'D’abord imprimez notre logo sur une feuille de papier ou afficher le comme image sur un autre appareil. Ensuite  placez la camera devant celui-ci et le modèle s’affichera'**
  String get arInstructions;

  /// No description provided for @arHereIsLogo.
  ///
  /// In fr, this message translates to:
  /// **'Voici le logo :'**
  String get arHereIsLogo;

  /// No description provided for @arCameraDenied.
  ///
  /// In fr, this message translates to:
  /// **'L\'accès à la caméra est nécessaire pour la réalité augmentée'**
  String get arCameraDenied;

  /// No description provided for @arDeviceUnsupported.
  ///
  /// In fr, this message translates to:
  /// **'Votre appareil ne supporte pas la réalité augmentée'**
  String get arDeviceUnsupported;

  /// No description provided for @arFailed.
  ///
  /// In fr, this message translates to:
  /// **'La réalité augmentée n\'a pas pu démarrer'**
  String get arFailed;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
