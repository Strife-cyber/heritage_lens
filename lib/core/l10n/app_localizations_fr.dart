// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get actionOk => 'Daccord';

  @override
  String get actionAgree => 'D\'accord';

  @override
  String get actionCancel => 'Annuler';

  @override
  String get actionSubmit => 'Soumettre';

  @override
  String get actionSend => 'Envoyer';

  @override
  String get actionBack => 'Retour';

  @override
  String get actionClose => 'Fermer';

  @override
  String get orSeparator => 'ou';

  @override
  String get googleButton => 'Connect with Google';

  @override
  String get loginTitle => 'Se Connecter';

  @override
  String get loginSubtitle => 'Ravi de vous revoir, vous nous avez manqué';

  @override
  String get emailLabel => 'Email';

  @override
  String get emailHint => 'Entrez votre email...';

  @override
  String get passwordLabel => 'Mot de passe';

  @override
  String get passwordHint => 'Entrez votre mot de passe...';

  @override
  String get noAccount => 'Vous n\'avez pas de compte ?';

  @override
  String get createAccountLink => 'Créer un compte';

  @override
  String get loginSuccess => 'Connexion réussie';

  @override
  String get registerTitle => 'Créer un Compte';

  @override
  String get registerSubtitle => 'Dites nous en plus sur vous';

  @override
  String get usernameLabel => 'Nom d\'utilisateur';

  @override
  String get usernameHint => 'Entrez votre nom d\'utilisateur';

  @override
  String get hasAccount => 'Vous avez déja un compte ?';

  @override
  String get signInLink => ' Se connecter';

  @override
  String get registerSuccess => 'Creation de compte réussie';

  @override
  String get validationEmailRequired => 'Veuillez entrer une adresse e-mail';

  @override
  String get validationEmailInvalid => 'Adresse e-mail invalide';

  @override
  String get validationPasswordRequired => 'Veuillez entrer un mot de passe';

  @override
  String get validationPasswordShort => 'Le mot de passe doit contenir au moins 8 caractères';

  @override
  String get validationUsernameRequired => 'Veuillez entrer un nom d\'utilisateur';

  @override
  String get authGoogleCanceled => 'La connexion Google a été annulée.';

  @override
  String get authGoogleFailed => 'Impossible de se connecter avec Google. Veuillez réessayer.';

  @override
  String get authUserDisabled => 'Ce compte a été désactivé';

  @override
  String get authWrongCredentials => 'E-mail ou mot de passe incorrect';

  @override
  String get authEmailInUse => 'Cette adresse e-mail est déjà utilisée';

  @override
  String get authWeakPassword => 'Le mot de passe est trop faible';

  @override
  String get authNetwork => 'Aucune connexion internet';

  @override
  String get authTooManyRequests => 'Trop de tentatives, réessayez plus tard';

  @override
  String get errorGeneric => 'Une erreur est survenue. Veuillez réessayer.';

  @override
  String get logoutTitle => 'Déconnexion';

  @override
  String get logoutMessage => 'Vous allez être déconnecté.';

  @override
  String get logoutSuccess => 'Deconnexion réussie';

  @override
  String get signInRequired => 'Veuillez vous connecter';

  @override
  String get signInToComment => 'Veuillez vous connecter pour commenter';

  @override
  String get signInToLike => 'Veuillez vous connecter pour liker';

  @override
  String get appTagline => 'Histoire et culture à travers la RA';

  @override
  String get searchHint => 'Rechercher un artéfact...';

  @override
  String get discoverHeading => 'Que cherchez-vous ?';

  @override
  String get categoryAll => 'Tous';

  @override
  String get discoverEmpty => 'Aucun trésor trouvé';

  @override
  String get discoverError => 'Impossible de charger les artéfacts';

  @override
  String get artifactLoadError => 'Impossible de charger l\'artéfact';

  @override
  String get artifactNotFound => 'Artéfact introuvable';

  @override
  String get description => 'Description';

  @override
  String get viewInAr => 'Voir en RA';

  @override
  String get favoriteAdded => 'Ajouté aux favoris';

  @override
  String get favoriteRemoved => 'Retiré des favoris';

  @override
  String get favoriteError => 'Le favori n\'a pas pu être enregistré';

  @override
  String get likeError => 'Le like n\'a pas pu être enregistré';

  @override
  String get favoriteAction => 'Favori';

  @override
  String get likeAction => 'J’aime';

  @override
  String get expandModel => 'Agrandir le modèle';

  @override
  String get collapseModel => 'Réduire le modèle';

  @override
  String get modelUnavailable => 'Modèle 3D indisponible';

  @override
  String get commentsTitle => 'Commentaires';

  @override
  String get commentHint => 'Écrivez un commentaire...';

  @override
  String get commentAdded => 'Commentaire ajouté';

  @override
  String get commentSendError => 'Le commentaire n\'a pas pu être envoyé';

  @override
  String get commentsLoadError => 'Erreur lors du chargement des commentaires';

  @override
  String get commentsEmpty => 'Soyez le premier à commenter !';

  @override
  String get anonymous => 'Anonyme';

  @override
  String profileGreeting(String name) {
    return 'Bonjour $name';
  }

  @override
  String get profileSubtitle => 'Alors, Qu’allons nous faire aujourd\'hui ?';

  @override
  String get addModel => 'Ajouter un Modèle';

  @override
  String get createSpace => 'Créer un Espace';

  @override
  String get statFavorites => 'Favoris';

  @override
  String get statModels => 'Modèles';

  @override
  String get profileEmptyTitle => 'Aucun modèle trouvé';

  @override
  String get profileEmptySubtitle => 'Ajoutez votre premier modèle';

  @override
  String get profileError => 'Impossible de charger le profil';

  @override
  String get spacesTitle => 'Espaces';

  @override
  String get spacesSubtitle => 'Rejoindre un espace partagé grace a un lien';

  @override
  String get spacesLinkLabel => 'Lien d\'invitation';

  @override
  String get spacesLinkHint => 'Entrez le lien de l\'espace ...';

  @override
  String get spacesJoin => 'Rejoindre';

  @override
  String get spacesExplainerTitle => 'C\'est quoi un espace partagé ?';

  @override
  String get spacesExplainer =>
      'Grace a l’espace partagé, vous pouvez placer des artéfacts sur un emplacement, et les autres pourront le voir a partir de la cameraAR. Un bon lien devrait ressembler a ceci : \n\nHeritageLens/c2f1f0d8-8a5e-4a6d-9f0f-4d6e3a6a86f1 \n\nHeritageLens/a8b6e52d-1e4f-46c7-9b1b-7c9a41f8d9e2';

  @override
  String get navHome => 'Accueil';

  @override
  String get navSpaces => 'Espaces';

  @override
  String get navProfile => 'Profil';

  @override
  String get pageNotFoundTitle => 'Page introuvable';

  @override
  String get pageNotFoundMessage => 'Cette page n\'existe pas ou a été déplacée';

  @override
  String get backHome => 'Retour à l\'accueil';

  @override
  String get comingSoonTitle => 'C\'est Pour Bientôt !';

  @override
  String get comingSoonMessage =>
      'Cette partie n\'est pas encore prête mais nous faisons tout pour que ce soit le cas';

  @override
  String get arGreeting => 'Hey !';

  @override
  String get arUnsupported =>
      'Votre appareil ne supporte pas notre module de réalité augmenté, donc Il y’a quelques étapes a suivre  pour  voir le modèle.';

  @override
  String get arInstructions =>
      'D’abord imprimez notre logo sur une feuille de papier ou afficher le comme image sur un autre appareil. Ensuite  placez la camera devant celui-ci et le modèle s’affichera';

  @override
  String get arHereIsLogo => 'Voici le logo :';

  @override
  String get arCameraDenied => 'L\'accès à la caméra est nécessaire pour la réalité augmentée';

  @override
  String get arDeviceUnsupported => 'Votre appareil ne supporte pas la réalité augmentée';

  @override
  String get arFailed => 'La réalité augmentée n\'a pas pu démarrer';
}
