import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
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
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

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
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('fr'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In fr, this message translates to:
  /// **'Silva'**
  String get appTitle;

  /// No description provided for @victoriesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Victoires'**
  String get victoriesTitle;

  /// No description provided for @endDayLabel.
  ///
  /// In fr, this message translates to:
  /// **'Terminer ma journée'**
  String get endDayLabel;

  /// No description provided for @endDayTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Noter mon humeur et clôturer la journée'**
  String get endDayTooltip;

  /// No description provided for @statsTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Graphiques et tendances'**
  String get statsTooltip;

  /// No description provided for @settingsTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Réglages et profil'**
  String get settingsTooltip;

  /// No description provided for @notifChannelDailyName.
  ///
  /// In fr, this message translates to:
  /// **'Rappel quotidien'**
  String get notifChannelDailyName;

  /// No description provided for @notifChannelDailyDescription.
  ///
  /// In fr, this message translates to:
  /// **'Rappel du soir pour terminer la journée'**
  String get notifChannelDailyDescription;

  /// No description provided for @notifChannelMorningName.
  ///
  /// In fr, this message translates to:
  /// **'Citation du matin'**
  String get notifChannelMorningName;

  /// No description provided for @notifChannelMorningDescription.
  ///
  /// In fr, this message translates to:
  /// **'Citation du jour le matin'**
  String get notifChannelMorningDescription;

  /// No description provided for @notifChannelDayReminderName.
  ///
  /// In fr, this message translates to:
  /// **'Rappel de la journée'**
  String get notifChannelDayReminderName;

  /// No description provided for @notifChannelDayReminderDescription.
  ///
  /// In fr, this message translates to:
  /// **'Rappels pour les petites victoires dans la journée'**
  String get notifChannelDayReminderDescription;

  /// No description provided for @notifChannelTestName.
  ///
  /// In fr, this message translates to:
  /// **'Notifications de test'**
  String get notifChannelTestName;

  /// No description provided for @notifChannelTestDescription.
  ///
  /// In fr, this message translates to:
  /// **'Canal pour les notifications de test'**
  String get notifChannelTestDescription;

  /// No description provided for @exportHistory.
  ///
  /// In fr, this message translates to:
  /// **'Exporter mon historique'**
  String get exportHistory;

  /// No description provided for @exportHistorySubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Partager un fichier JSON de vos entrées'**
  String get exportHistorySubtitle;

  /// No description provided for @exportHistoryDone.
  ///
  /// In fr, this message translates to:
  /// **'Historique exporté'**
  String get exportHistoryDone;

  /// No description provided for @reminderTimesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Heures des rappels'**
  String get reminderTimesTitle;

  /// No description provided for @morningReminderTime.
  ///
  /// In fr, this message translates to:
  /// **'Citation du matin'**
  String get morningReminderTime;

  /// No description provided for @eveningReminderTime.
  ///
  /// In fr, this message translates to:
  /// **'Rappel du soir'**
  String get eveningReminderTime;

  /// No description provided for @reengagementTitle.
  ///
  /// In fr, this message translates to:
  /// **'Vous nous manquez'**
  String get reengagementTitle;

  /// No description provided for @reengagementBody.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrez Silva quand vous pouvez — votre arbre vous attend.'**
  String get reengagementBody;

  /// No description provided for @analyticsConsentTitle.
  ///
  /// In fr, this message translates to:
  /// **'Statistiques'**
  String get analyticsConsentTitle;

  /// No description provided for @analyticsConsentBody.
  ///
  /// In fr, this message translates to:
  /// **'Aider à améliorer Silva avec des statistiques d\'utilisation anonymes ? Vous pourrez changer cela dans les réglages.'**
  String get analyticsConsentBody;

  /// No description provided for @analyticsConsentAccept.
  ///
  /// In fr, this message translates to:
  /// **'Accepter'**
  String get analyticsConsentAccept;

  /// No description provided for @analyticsConsentDecline.
  ///
  /// In fr, this message translates to:
  /// **'Refuser'**
  String get analyticsConsentDecline;

  /// No description provided for @continueWithoutAccount.
  ///
  /// In fr, this message translates to:
  /// **'Continuer sans compte'**
  String get continueWithoutAccount;

  /// No description provided for @linkAccountTitle.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarder mes données'**
  String get linkAccountTitle;

  /// No description provided for @linkAccountSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous avec Google ou Apple pour synchroniser vos appareils.'**
  String get linkAccountSubtitle;

  /// No description provided for @linkAccountButton.
  ///
  /// In fr, this message translates to:
  /// **'Lier un compte'**
  String get linkAccountButton;

  /// No description provided for @congratulationsMessage.
  ///
  /// In fr, this message translates to:
  /// **'Bravo ! Vous avez terminé {count} victoire{pluralSuffix} aujourd\'hui.'**
  String congratulationsMessage(int count, String pluralSuffix);

  /// No description provided for @settingsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres'**
  String get settingsTitle;

  /// No description provided for @chooseTheme.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un thème'**
  String get chooseTheme;

  /// No description provided for @colors.
  ///
  /// In fr, this message translates to:
  /// **'Couleurs'**
  String get colors;

  /// No description provided for @seasons.
  ///
  /// In fr, this message translates to:
  /// **'Saisons'**
  String get seasons;

  /// No description provided for @dark.
  ///
  /// In fr, this message translates to:
  /// **'Sombre'**
  String get dark;

  /// No description provided for @notifications.
  ///
  /// In fr, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @active.
  ///
  /// In fr, this message translates to:
  /// **'Actives'**
  String get active;

  /// No description provided for @inactive.
  ///
  /// In fr, this message translates to:
  /// **'Désactivées'**
  String get inactive;

  /// No description provided for @testNotifications.
  ///
  /// In fr, this message translates to:
  /// **'Test Notifications'**
  String get testNotifications;

  /// No description provided for @sendTest.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer un test'**
  String get sendTest;

  /// No description provided for @about.
  ///
  /// In fr, this message translates to:
  /// **'À propos'**
  String get about;

  /// No description provided for @logout.
  ///
  /// In fr, this message translates to:
  /// **'Se déconnecter'**
  String get logout;

  /// No description provided for @logoutConfirmation.
  ///
  /// In fr, this message translates to:
  /// **'Voulez-vous vraiment vous déconnecter ?'**
  String get logoutConfirmation;

  /// No description provided for @cancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get close;

  /// No description provided for @aboutDescription.
  ///
  /// In fr, this message translates to:
  /// **'Une application pour vous accompagner dans votre parcours post-partum. Chaque petit pas compte.'**
  String get aboutDescription;

  /// No description provided for @victoryWater.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai bu un grand verre d\'eau'**
  String get victoryWater;

  /// No description provided for @victoryShower.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai pris ma douche'**
  String get victoryShower;

  /// No description provided for @victoryHelp.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai demandé de l\'aide'**
  String get victoryHelp;

  /// No description provided for @victoryMeal.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai mangé un repas chaud'**
  String get victoryMeal;

  /// No description provided for @victoryBreathe.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai respiré 1 minute'**
  String get victoryBreathe;

  /// No description provided for @victoryBaby.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai posé le bébé 5 min'**
  String get victoryBaby;

  /// No description provided for @victoryNo.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai dit \"Non\"'**
  String get victoryNo;

  /// No description provided for @victorySmile.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai souri'**
  String get victorySmile;

  /// No description provided for @victorySun.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai vu le soleil 5 min'**
  String get victorySun;

  /// No description provided for @victoryReminderWater.
  ///
  /// In fr, this message translates to:
  /// **'boire un grand verre d\'eau'**
  String get victoryReminderWater;

  /// No description provided for @victoryReminderShower.
  ///
  /// In fr, this message translates to:
  /// **'prendre votre douche'**
  String get victoryReminderShower;

  /// No description provided for @victoryReminderHelp.
  ///
  /// In fr, this message translates to:
  /// **'demander de l\'aide'**
  String get victoryReminderHelp;

  /// No description provided for @victoryReminderMeal.
  ///
  /// In fr, this message translates to:
  /// **'manger un repas chaud'**
  String get victoryReminderMeal;

  /// No description provided for @victoryReminderBreathe.
  ///
  /// In fr, this message translates to:
  /// **'respirer 1 minute'**
  String get victoryReminderBreathe;

  /// No description provided for @victoryReminderBaby.
  ///
  /// In fr, this message translates to:
  /// **'poser le bébé 5 min'**
  String get victoryReminderBaby;

  /// No description provided for @victoryReminderNo.
  ///
  /// In fr, this message translates to:
  /// **'dire \"Non\"'**
  String get victoryReminderNo;

  /// No description provided for @victoryReminderSmile.
  ///
  /// In fr, this message translates to:
  /// **'sourire'**
  String get victoryReminderSmile;

  /// No description provided for @victoryReminderSun.
  ///
  /// In fr, this message translates to:
  /// **'voir le soleil 5 min'**
  String get victoryReminderSun;

  /// No description provided for @victoryVitamins.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai pris mes vitamines'**
  String get victoryVitamins;

  /// No description provided for @victoryWater2L.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai bu 2L d\'eau'**
  String get victoryWater2L;

  /// No description provided for @victoryLegs.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai surélevé mes jambes'**
  String get victoryLegs;

  /// No description provided for @victoryBelly.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai hydraté mon ventre'**
  String get victoryBelly;

  /// No description provided for @victoryTalkBaby.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai parlé au bébé'**
  String get victoryTalkBaby;

  /// No description provided for @victoryWalk15.
  ///
  /// In fr, this message translates to:
  /// **'Petite marche (15 min)'**
  String get victoryWalk15;

  /// No description provided for @victoryBreastfeed.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai allaité/donné le biberon sereinement'**
  String get victoryBreastfeed;

  /// No description provided for @victorySleepBaby.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai dormi quand bébé dormait'**
  String get victorySleepBaby;

  /// No description provided for @victoryScreens.
  ///
  /// In fr, this message translates to:
  /// **'Déconnexion écrans (1h)'**
  String get victoryScreens;

  /// No description provided for @victoryRead.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai lu 10 pages'**
  String get victoryRead;

  /// No description provided for @victoryTidy.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai rangé une pièce'**
  String get victoryTidy;

  /// No description provided for @victoryMeditate.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai médité'**
  String get victoryMeditate;

  /// No description provided for @victoryCallFriend.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai appelé un(e) ami(e)'**
  String get victoryCallFriend;

  /// No description provided for @victorySnack.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai préparé une collation saine'**
  String get victorySnack;

  /// No description provided for @victoryResting.
  ///
  /// In fr, this message translates to:
  /// **'Je me suis reposé'**
  String get victoryResting;

  /// No description provided for @victoryDeepBreath.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai respiré profondément'**
  String get victoryDeepBreath;

  /// No description provided for @victoryBreak.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai fait une pause'**
  String get victoryBreak;

  /// No description provided for @victoryExercise.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai fait de l\'exercice'**
  String get victoryExercise;

  /// No description provided for @victoryMeTime.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai pris un moment pour moi'**
  String get victoryMeTime;

  /// No description provided for @victoryReminderVitamins.
  ///
  /// In fr, this message translates to:
  /// **'prendre vos vitamines'**
  String get victoryReminderVitamins;

  /// No description provided for @victoryReminderWater2L.
  ///
  /// In fr, this message translates to:
  /// **'boire 2L d\'eau'**
  String get victoryReminderWater2L;

  /// No description provided for @victoryReminderLegs.
  ///
  /// In fr, this message translates to:
  /// **'surélever vos jambes'**
  String get victoryReminderLegs;

  /// No description provided for @victoryReminderBelly.
  ///
  /// In fr, this message translates to:
  /// **'hydrater votre ventre'**
  String get victoryReminderBelly;

  /// No description provided for @victoryReminderTalkBaby.
  ///
  /// In fr, this message translates to:
  /// **'parler au bébé'**
  String get victoryReminderTalkBaby;

  /// No description provided for @victoryReminderWalk15.
  ///
  /// In fr, this message translates to:
  /// **'faire une petite marche (15 min)'**
  String get victoryReminderWalk15;

  /// No description provided for @victoryReminderBreastfeed.
  ///
  /// In fr, this message translates to:
  /// **'allaiter/donner le biberon sereinement'**
  String get victoryReminderBreastfeed;

  /// No description provided for @victoryReminderSleepBaby.
  ///
  /// In fr, this message translates to:
  /// **'dormir quand bébé dort'**
  String get victoryReminderSleepBaby;

  /// No description provided for @victoryReminderScreens.
  ///
  /// In fr, this message translates to:
  /// **'vous déconnecter des écrans (1h)'**
  String get victoryReminderScreens;

  /// No description provided for @victoryReminderRead.
  ///
  /// In fr, this message translates to:
  /// **'lire 10 pages'**
  String get victoryReminderRead;

  /// No description provided for @victoryReminderTidy.
  ///
  /// In fr, this message translates to:
  /// **'ranger une pièce'**
  String get victoryReminderTidy;

  /// No description provided for @victoryReminderMeditate.
  ///
  /// In fr, this message translates to:
  /// **'méditer'**
  String get victoryReminderMeditate;

  /// No description provided for @victoryReminderCallFriend.
  ///
  /// In fr, this message translates to:
  /// **'appeler un(e) ami(e)'**
  String get victoryReminderCallFriend;

  /// No description provided for @victoryReminderSnack.
  ///
  /// In fr, this message translates to:
  /// **'préparer une collation saine'**
  String get victoryReminderSnack;

  /// No description provided for @victoryReminderResting.
  ///
  /// In fr, this message translates to:
  /// **'vous reposer'**
  String get victoryReminderResting;

  /// No description provided for @victoryReminderDeepBreath.
  ///
  /// In fr, this message translates to:
  /// **'respirer profondément'**
  String get victoryReminderDeepBreath;

  /// No description provided for @victoryReminderBreak.
  ///
  /// In fr, this message translates to:
  /// **'faire une pause'**
  String get victoryReminderBreak;

  /// No description provided for @victoryReminderExercise.
  ///
  /// In fr, this message translates to:
  /// **'faire de l\'exercice'**
  String get victoryReminderExercise;

  /// No description provided for @victoryReminderMeTime.
  ///
  /// In fr, this message translates to:
  /// **'prendre un moment pour vous'**
  String get victoryReminderMeTime;

  /// No description provided for @today.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd\'hui'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In fr, this message translates to:
  /// **'Hier'**
  String get yesterday;

  /// No description provided for @dayNotFilled.
  ///
  /// In fr, this message translates to:
  /// **'Jour non rempli'**
  String get dayNotFilled;

  /// No description provided for @history.
  ///
  /// In fr, this message translates to:
  /// **'Historique'**
  String get history;

  /// No description provided for @loginError.
  ///
  /// In fr, this message translates to:
  /// **'Erreur de connexion: {error}'**
  String loginError(String error);

  /// No description provided for @welcomeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Bienvenue sur\nSilva'**
  String get welcomeTitle;

  /// No description provided for @welcomeSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Votre espace de sérénité'**
  String get welcomeSubtitle;

  /// No description provided for @continueWithGoogle.
  ///
  /// In fr, this message translates to:
  /// **'Commencer avec Google'**
  String get continueWithGoogle;

  /// No description provided for @finishDayTitle.
  ///
  /// In fr, this message translates to:
  /// **'Terminer {date}'**
  String finishDayTitle(String date);

  /// No description provided for @howDoYouFeel.
  ///
  /// In fr, this message translates to:
  /// **'Comment vous sentez-vous aujourd\'hui ?'**
  String get howDoYouFeel;

  /// No description provided for @howWasYourDay.
  ///
  /// In fr, this message translates to:
  /// **'Comment s\'est passée votre journée ?'**
  String get howWasYourDay;

  /// No description provided for @wordAboutDay.
  ///
  /// In fr, this message translates to:
  /// **'Un mot sur votre journée ?'**
  String get wordAboutDay;

  /// No description provided for @share.
  ///
  /// In fr, this message translates to:
  /// **'Partager'**
  String get share;

  /// No description provided for @validate.
  ///
  /// In fr, this message translates to:
  /// **'Valider'**
  String get validate;

  /// No description provided for @everyStepCounts.
  ///
  /// In fr, this message translates to:
  /// **'Chaque petit pas compte 🌱'**
  String get everyStepCounts;

  /// No description provided for @selectMoodError.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez sélectionner votre humeur'**
  String get selectMoodError;

  /// No description provided for @quitWithoutSaving.
  ///
  /// In fr, this message translates to:
  /// **'Quitter sans enregistrer ?'**
  String get quitWithoutSaving;

  /// No description provided for @quitWithoutSavingMessage.
  ///
  /// In fr, this message translates to:
  /// **'Vous n\'avez pas encore enregistré votre humeur. Êtes-vous sûr de vouloir quitter ?'**
  String get quitWithoutSavingMessage;

  /// No description provided for @quit.
  ///
  /// In fr, this message translates to:
  /// **'Quitter'**
  String get quit;

  /// No description provided for @shareTitle.
  ///
  /// In fr, this message translates to:
  /// **'🌟 Ma journée du {date}'**
  String shareTitle(String date);

  /// No description provided for @shareVictories.
  ///
  /// In fr, this message translates to:
  /// **'{count} victoire{plural} accomplie{plural} :'**
  String shareVictories(int count, String plural);

  /// No description provided for @shareMood.
  ///
  /// In fr, this message translates to:
  /// **'💭 Comment je me sens : {mood}'**
  String shareMood(String mood);

  /// No description provided for @emotionExhausted.
  ///
  /// In fr, this message translates to:
  /// **'Épuisée'**
  String get emotionExhausted;

  /// No description provided for @emotionSad.
  ///
  /// In fr, this message translates to:
  /// **'Triste / Débordée'**
  String get emotionSad;

  /// No description provided for @emotionAnxious.
  ///
  /// In fr, this message translates to:
  /// **'Anxieuse'**
  String get emotionAnxious;

  /// No description provided for @emotionNeutral.
  ///
  /// In fr, this message translates to:
  /// **'Bof / Neutre'**
  String get emotionNeutral;

  /// No description provided for @emotionCalm.
  ///
  /// In fr, this message translates to:
  /// **'OK / Calme'**
  String get emotionCalm;

  /// No description provided for @emotionHappy.
  ///
  /// In fr, this message translates to:
  /// **'Fière / Joyeuse'**
  String get emotionHappy;

  /// No description provided for @language.
  ///
  /// In fr, this message translates to:
  /// **'Langue'**
  String get language;

  /// No description provided for @systemDefault.
  ///
  /// In fr, this message translates to:
  /// **'Système par défaut'**
  String get systemDefault;

  /// No description provided for @french.
  ///
  /// In fr, this message translates to:
  /// **'Français'**
  String get french;

  /// No description provided for @english.
  ///
  /// In fr, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @spanish.
  ///
  /// In fr, this message translates to:
  /// **'Espagnol'**
  String get spanish;

  /// No description provided for @notifFinishDay.
  ///
  /// In fr, this message translates to:
  /// **'Terminer votre journée'**
  String get notifFinishDay;

  /// No description provided for @notifFinishDayBody.
  ///
  /// In fr, this message translates to:
  /// **'{name}, n\'oubliez pas de terminer votre journée et de noter votre humeur !'**
  String notifFinishDayBody(String name);

  /// No description provided for @notifFinishNow.
  ///
  /// In fr, this message translates to:
  /// **'Terminer maintenant'**
  String get notifFinishNow;

  /// No description provided for @notifGoodMorning.
  ///
  /// In fr, this message translates to:
  /// **'Bonjour {name} !'**
  String notifGoodMorning(String name);

  /// No description provided for @notifQuoteOfDay.
  ///
  /// In fr, this message translates to:
  /// **'Votre citation du jour : {quote}'**
  String notifQuoteOfDay(String quote);

  /// No description provided for @notifReminder.
  ///
  /// In fr, this message translates to:
  /// **'Petit rappel 💚'**
  String get notifReminder;

  /// No description provided for @notifReminderBody.
  ///
  /// In fr, this message translates to:
  /// **'{name}, n\'oubliez pas de {victory}'**
  String notifReminderBody(String name, String victory);

  /// No description provided for @notifActionDone.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai fait cette action'**
  String get notifActionDone;

  /// No description provided for @treeRegenerated.
  ///
  /// In fr, this message translates to:
  /// **'Arbre régénéré à partir de {days} jours d\'historique.'**
  String treeRegenerated(int days);

  /// No description provided for @treeInfo1.
  ///
  /// In fr, this message translates to:
  /// **'• Chaque jour rempli fait pousser l\'arbre 🌱'**
  String get treeInfo1;

  /// No description provided for @treeInfo2.
  ///
  /// In fr, this message translates to:
  /// **'• Les jours positifs font fleurir l\'arbre 🌸'**
  String get treeInfo2;

  /// No description provided for @treeInfo3.
  ///
  /// In fr, this message translates to:
  /// **'• Les jours difficiles peuvent causer des feuilles mortes 🍂'**
  String get treeInfo3;

  /// No description provided for @treeAge.
  ///
  /// In fr, this message translates to:
  /// **'Âge: {age} jours'**
  String treeAge(int age);

  /// No description provided for @treeBranches.
  ///
  /// In fr, this message translates to:
  /// **'Branches: {count}'**
  String treeBranches(int count);

  /// No description provided for @treeLeaves.
  ///
  /// In fr, this message translates to:
  /// **'Feuilles: {count}'**
  String treeLeaves(int count);

  /// No description provided for @treeFlowers.
  ///
  /// In fr, this message translates to:
  /// **'Fleurs: {count}'**
  String treeFlowers(int count);

  /// No description provided for @treeInfoTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mon Arbre'**
  String get treeInfoTitle;

  /// No description provided for @treeInfoSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Informations de croissance'**
  String get treeInfoSubtitle;

  /// No description provided for @treeInfoDescription.
  ///
  /// In fr, this message translates to:
  /// **'Cet arbre représente votre croissance personnelle. Chaque jour que vous complétez, chaque victoire que vous accomplissez, et chaque émotion que vous exprimez contribuent à faire grandir votre arbre unique.'**
  String get treeInfoDescription;

  /// No description provided for @treeInfoHowItWorks.
  ///
  /// In fr, this message translates to:
  /// **'Comment ça fonctionne'**
  String get treeInfoHowItWorks;

  /// No description provided for @treeInfoLeavesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Feuilles'**
  String get treeInfoLeavesTitle;

  /// No description provided for @treeInfoLeavesDescription.
  ///
  /// In fr, this message translates to:
  /// **'Gagnez des feuilles en complétant vos victoires quotidiennes. Utilisez-les pour décorer votre arbre !'**
  String get treeInfoLeavesDescription;

  /// No description provided for @treeInfoFlowersTitle.
  ///
  /// In fr, this message translates to:
  /// **'Fleurs'**
  String get treeInfoFlowersTitle;

  /// No description provided for @treeInfoFlowersDescription.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez une fleur par jour pour embellir votre arbre. Les fleurs sont gagnées grâce à votre streak quotidien !'**
  String get treeInfoFlowersDescription;

  /// No description provided for @treeInfoSpecialFlowersTitle.
  ///
  /// In fr, this message translates to:
  /// **'Fleurs uniques spéciales'**
  String get treeInfoSpecialFlowersTitle;

  /// No description provided for @treeInfoSpecialFlowersDescription.
  ///
  /// In fr, this message translates to:
  /// **'Maintenez votre streak pour débloquer des fleurs rares et uniques ! Des fleurs spéciales apparaissent à 3 jours, 7 jours (1 semaine) et 30 jours de streak consécutifs. Chaque étape de votre parcours mérite d\'être célébrée !'**
  String get treeInfoSpecialFlowersDescription;

  /// No description provided for @treeInfoStats.
  ///
  /// In fr, this message translates to:
  /// **'Statistiques'**
  String get treeInfoStats;

  /// No description provided for @treeInfoStreak.
  ///
  /// In fr, this message translates to:
  /// **'Streak: {days} {days, plural, =1 {jour} other {jours}}'**
  String treeInfoStreak(int days);

  /// No description provided for @treeInfoTip.
  ///
  /// In fr, this message translates to:
  /// **'La régularité est la clé de la croissance !'**
  String get treeInfoTip;

  /// No description provided for @sendFeedback.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer un feedback'**
  String get sendFeedback;

  /// No description provided for @sendFeedbackSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Partagez vos idées et suggestions'**
  String get sendFeedbackSubtitle;

  /// No description provided for @feedbackEmailSubject.
  ///
  /// In fr, this message translates to:
  /// **'Feedback Silva'**
  String get feedbackEmailSubject;

  /// No description provided for @feedbackEmailError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d\'ouvrir le client email'**
  String get feedbackEmailError;

  /// No description provided for @thoughtOfTheDay.
  ///
  /// In fr, this message translates to:
  /// **'PENSÉE DU JOUR'**
  String get thoughtOfTheDay;

  /// No description provided for @victoryAlreadyCompleted.
  ///
  /// In fr, this message translates to:
  /// **'Cette victoire est déjà complétée. Vous pouvez la supprimer depuis l\'onglet Historique en glissant vers la gauche ou la droite.'**
  String get victoryAlreadyCompleted;

  /// No description provided for @statistics.
  ///
  /// In fr, this message translates to:
  /// **'Statistiques'**
  String get statistics;

  /// No description provided for @weekly.
  ///
  /// In fr, this message translates to:
  /// **'Hebdomadaire'**
  String get weekly;

  /// No description provided for @monthly.
  ///
  /// In fr, this message translates to:
  /// **'Mensuel'**
  String get monthly;

  /// No description provided for @victoriesChart.
  ///
  /// In fr, this message translates to:
  /// **'Victoires quotidiennes'**
  String get victoriesChart;

  /// No description provided for @moodTrend.
  ///
  /// In fr, this message translates to:
  /// **'Tendance d\'humeur'**
  String get moodTrend;

  /// No description provided for @noDataYet.
  ///
  /// In fr, this message translates to:
  /// **'Aucune donnée pour le moment'**
  String get noDataYet;

  /// No description provided for @startAddingVictories.
  ///
  /// In fr, this message translates to:
  /// **'Commencez à ajouter des victoires pour voir vos progrès'**
  String get startAddingVictories;

  /// No description provided for @statsOverview.
  ///
  /// In fr, this message translates to:
  /// **'Aperçu'**
  String get statsOverview;

  /// No description provided for @statsPeriod7.
  ///
  /// In fr, this message translates to:
  /// **'7 jours'**
  String get statsPeriod7;

  /// No description provided for @statsPeriod30.
  ///
  /// In fr, this message translates to:
  /// **'30 jours'**
  String get statsPeriod30;

  /// No description provided for @statsTotalVictories.
  ///
  /// In fr, this message translates to:
  /// **'Victoires totales'**
  String get statsTotalVictories;

  /// No description provided for @statsAvgPerDay.
  ///
  /// In fr, this message translates to:
  /// **'Moy. / jour'**
  String get statsAvgPerDay;

  /// No description provided for @statsBestDay.
  ///
  /// In fr, this message translates to:
  /// **'Meilleur jour'**
  String get statsBestDay;

  /// No description provided for @statsAverageMood.
  ///
  /// In fr, this message translates to:
  /// **'Humeur moyenne'**
  String get statsAverageMood;

  /// No description provided for @statsActiveDays.
  ///
  /// In fr, this message translates to:
  /// **'Jours suivis'**
  String get statsActiveDays;

  /// No description provided for @statsActiveDaysValue.
  ///
  /// In fr, this message translates to:
  /// **'{active}/{total}'**
  String statsActiveDaysValue(int active, int total);

  /// No description provided for @statsMoodDistribution.
  ///
  /// In fr, this message translates to:
  /// **'Répartition des humeurs'**
  String get statsMoodDistribution;

  /// No description provided for @statsTopVictories.
  ///
  /// In fr, this message translates to:
  /// **'Tes victoires préférées'**
  String get statsTopVictories;

  /// No description provided for @statsWeekdayPattern.
  ///
  /// In fr, this message translates to:
  /// **'Rythme de la semaine'**
  String get statsWeekdayPattern;

  /// No description provided for @statsMostProductive.
  ///
  /// In fr, this message translates to:
  /// **'Jour le plus productif : {day}'**
  String statsMostProductive(String day);

  /// No description provided for @statsNoMood.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore d\'humeur'**
  String get statsNoMood;

  /// No description provided for @statsVictoriesCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{{count} victoire} other{{count} victoires}}'**
  String statsVictoriesCount(int count);

  /// No description provided for @statsTimesCompleted.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 fois} other{{count} fois}}'**
  String statsTimesCompleted(int count);

  /// No description provided for @statsInsight.
  ///
  /// In fr, this message translates to:
  /// **'Observation'**
  String get statsInsight;

  /// No description provided for @statsNoMoodLogged.
  ///
  /// In fr, this message translates to:
  /// **'Enregistre ton humeur pour voir la répartition'**
  String get statsNoMoodLogged;

  /// No description provided for @statsNoVictoriesLogged.
  ///
  /// In fr, this message translates to:
  /// **'Aucune victoire sur cette période'**
  String get statsNoVictoriesLogged;

  /// No description provided for @statsCompletionRate.
  ///
  /// In fr, this message translates to:
  /// **'{percent}% des jours'**
  String statsCompletionRate(int percent);

  /// No description provided for @streakDays.
  ///
  /// In fr, this message translates to:
  /// **'Série : {days} {days, plural, =1 {jour} other {jours}}'**
  String streakDays(int days);

  /// No description provided for @wateredStreakFlower.
  ///
  /// In fr, this message translates to:
  /// **'Série mise à jour ! Série : {streak} {streak, plural, =1 {jour} other {jours}}. +1 Fleur !'**
  String wateredStreakFlower(int streak);

  /// No description provided for @alreadyAddedFlowerToday.
  ///
  /// In fr, this message translates to:
  /// **'Fleur déjà ajoutée aujourd\'hui ! Revenez demain.'**
  String get alreadyAddedFlowerToday;

  /// No description provided for @noLeavesAvailable.
  ///
  /// In fr, this message translates to:
  /// **'Aucune feuille disponible. Accomplissez des victoires pour gagner des feuilles !'**
  String get noLeavesAvailable;

  /// No description provided for @alreadyFlowerAvailableIn.
  ///
  /// In fr, this message translates to:
  /// **'Fleur déjà ajoutée ! Disponible dans {hours}h et {minutes}min'**
  String alreadyFlowerAvailableIn(int hours, int minutes);

  /// No description provided for @alreadyFlowerAvailableInMinutes.
  ///
  /// In fr, this message translates to:
  /// **'Fleur déjà ajoutée ! Disponible dans {minutes}min'**
  String alreadyFlowerAvailableInMinutes(int minutes);

  /// No description provided for @leafButton.
  ///
  /// In fr, this message translates to:
  /// **'Feuille'**
  String get leafButton;

  /// No description provided for @flowerButton.
  ///
  /// In fr, this message translates to:
  /// **'Fleur'**
  String get flowerButton;

  /// No description provided for @waterDone.
  ///
  /// In fr, this message translates to:
  /// **'Fait'**
  String get waterDone;

  /// No description provided for @resetTreeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser l\'arbre'**
  String get resetTreeTitle;

  /// No description provided for @resetTreeConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser l\'arbre à l\'âge 10 sans feuilles ni fleurs ?'**
  String get resetTreeConfirm;

  /// No description provided for @reset.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser'**
  String get reset;

  /// No description provided for @resetTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser'**
  String get resetTooltip;

  /// No description provided for @treeInfoTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Infos arbre'**
  String get treeInfoTooltip;

  /// No description provided for @appleSignInComingSoon.
  ///
  /// In fr, this message translates to:
  /// **'Connexion Apple bientôt disponible !'**
  String get appleSignInComingSoon;

  /// No description provided for @continueWithApple.
  ///
  /// In fr, this message translates to:
  /// **'Commencer avec Apple'**
  String get continueWithApple;

  /// No description provided for @termsOfService.
  ///
  /// In fr, this message translates to:
  /// **'En continuant, vous acceptez nos conditions d\'utilisation'**
  String get termsOfService;

  /// No description provided for @testNotificationsSent.
  ///
  /// In fr, this message translates to:
  /// **'Notifications de test envoyées !'**
  String get testNotificationsSent;

  /// No description provided for @soundEffects.
  ///
  /// In fr, this message translates to:
  /// **'Effets sonores'**
  String get soundEffects;

  /// No description provided for @hapticFeedback.
  ///
  /// In fr, this message translates to:
  /// **'Retour haptique'**
  String get hapticFeedback;

  /// No description provided for @enabled.
  ///
  /// In fr, this message translates to:
  /// **'Activé'**
  String get enabled;

  /// No description provided for @specialFlowerUnlocked.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez débloqué une fleur spéciale ! 🌸'**
  String get specialFlowerUnlocked;

  /// No description provided for @category.
  ///
  /// In fr, this message translates to:
  /// **'Parcours'**
  String get category;

  /// No description provided for @selectCategory.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un parcours'**
  String get selectCategory;

  /// No description provided for @categoryChanged.
  ///
  /// In fr, this message translates to:
  /// **'Parcours mis à jour'**
  String get categoryChanged;

  /// No description provided for @categoryChangedMessage.
  ///
  /// In fr, this message translates to:
  /// **'Vos victoires d\'aujourd\'hui ont été mises à jour selon votre nouveau parcours.'**
  String get categoryChangedMessage;

  /// No description provided for @categoryFutureMamanName.
  ///
  /// In fr, this message translates to:
  /// **'Future Maman'**
  String get categoryFutureMamanName;

  /// No description provided for @categoryNouvelleMamanName.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle Maman'**
  String get categoryNouvelleMamanName;

  /// No description provided for @categorySereniteQuotidienneName.
  ///
  /// In fr, this message translates to:
  /// **'Sérénité Quotidienne'**
  String get categorySereniteQuotidienneName;

  /// No description provided for @categoryFutureMamanDescription.
  ///
  /// In fr, this message translates to:
  /// **'Parcours de bien-être et de sérénité spécifiquement conçu pour accompagner les femmes enceintes tout au long de leur grossesse.'**
  String get categoryFutureMamanDescription;

  /// No description provided for @categoryNouvelleMamanDescription.
  ///
  /// In fr, this message translates to:
  /// **'Un soutien quotidien pour les nouvelles mamans, axé sur la récupération, le repos et la reconnaissance des petites victoires après l\'accouchement.'**
  String get categoryNouvelleMamanDescription;

  /// No description provided for @categorySereniteQuotidienneDescription.
  ///
  /// In fr, this message translates to:
  /// **'Un guide pour cultiver le calme et l\'équilibre au jour le jour, adapté à toute personne cherchant à améliorer son bien-être général.'**
  String get categorySereniteQuotidienneDescription;

  /// No description provided for @loadingHistory.
  ///
  /// In fr, this message translates to:
  /// **'Chargement de l\'historique...'**
  String get loadingHistory;

  /// No description provided for @onboardingTitle.
  ///
  /// In fr, this message translates to:
  /// **'Où en êtes-vous dans votre cycle de sérénité ?'**
  String get onboardingTitle;

  /// No description provided for @onboardingSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez le parcours qui vous correspond le mieux.'**
  String get onboardingSubtitle;

  /// No description provided for @onboardingContinue.
  ///
  /// In fr, this message translates to:
  /// **'Commencer'**
  String get onboardingContinue;

  /// No description provided for @notifPrimerTitle.
  ///
  /// In fr, this message translates to:
  /// **'Rappels bienveillants'**
  String get notifPrimerTitle;

  /// No description provided for @notifPrimerBody.
  ///
  /// In fr, this message translates to:
  /// **'Silva peut vous envoyer une citation du matin et un petit rappel le soir pour clôturer votre journée. Vous pourrez modifier cela à tout moment dans les réglages.'**
  String get notifPrimerBody;

  /// No description provided for @notifPrimerEnable.
  ///
  /// In fr, this message translates to:
  /// **'Activer les rappels'**
  String get notifPrimerEnable;

  /// No description provided for @notifPrimerLater.
  ///
  /// In fr, this message translates to:
  /// **'Plus tard'**
  String get notifPrimerLater;

  /// No description provided for @noHistoryYet.
  ///
  /// In fr, this message translates to:
  /// **'Aucun historique pour le moment'**
  String get noHistoryYet;

  /// No description provided for @shareTreeText.
  ///
  /// In fr, this message translates to:
  /// **'Mon arbre de croissance 🌳✨ #Silva'**
  String get shareTreeText;

  /// No description provided for @shareThoughtText.
  ///
  /// In fr, this message translates to:
  /// **'Une pensée pour toi ✨ #Silva'**
  String get shareThoughtText;

  /// No description provided for @deleteVictoryTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer cette victoire ?'**
  String get deleteVictoryTitle;

  /// No description provided for @deleteVictoryMessage.
  ///
  /// In fr, this message translates to:
  /// **'Cette action est irréversible.'**
  String get deleteVictoryMessage;

  /// No description provided for @delete.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get delete;

  /// No description provided for @shareErrorWithMessage.
  ///
  /// In fr, this message translates to:
  /// **'Erreur lors du partage : {message}'**
  String shareErrorWithMessage(String message);

  /// No description provided for @genericErrorWithMessage.
  ///
  /// In fr, this message translates to:
  /// **'Erreur : {message}'**
  String genericErrorWithMessage(String message);

  /// No description provided for @deleteAccount.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer mon compte'**
  String get deleteAccount;

  /// No description provided for @deleteAccountWarning.
  ///
  /// In fr, this message translates to:
  /// **'Toutes vos données (arbre, historique, paramètres) seront effacées définitivement. Cette action est irréversible.'**
  String get deleteAccountWarning;

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer définitivement'**
  String get deleteAccountConfirm;

  /// No description provided for @deleteAccountDone.
  ///
  /// In fr, this message translates to:
  /// **'Votre compte a été supprimé.'**
  String get deleteAccountDone;

  /// No description provided for @deleteAccountFailedReauth.
  ///
  /// In fr, this message translates to:
  /// **'Merci de vous reconnecter pour confirmer la suppression du compte.'**
  String get deleteAccountFailedReauth;

  /// No description provided for @privacyPolicy.
  ///
  /// In fr, this message translates to:
  /// **'Politique de confidentialité'**
  String get privacyPolicy;

  /// No description provided for @termsOfServiceTitle.
  ///
  /// In fr, this message translates to:
  /// **'Conditions d\'utilisation'**
  String get termsOfServiceTitle;

  /// No description provided for @privacyPolicyUrl.
  ///
  /// In fr, this message translates to:
  /// **'https://silva-app.github.io/privacy'**
  String get privacyPolicyUrl;

  /// No description provided for @termsOfServiceUrl.
  ///
  /// In fr, this message translates to:
  /// **'https://silva-app.github.io/terms'**
  String get termsOfServiceUrl;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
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
