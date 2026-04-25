// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Silva';

  @override
  String get victoriesTitle => 'Victoires';

  @override
  String get endDayLabel => 'Terminer ma journée';

  @override
  String get endDayTooltip => 'Noter mon humeur et clôturer la journée';

  @override
  String get statsTooltip => 'Graphiques et tendances';

  @override
  String get settingsTooltip => 'Réglages et profil';

  @override
  String get notifChannelDailyName => 'Rappel quotidien';

  @override
  String get notifChannelDailyDescription =>
      'Rappel du soir pour terminer la journée';

  @override
  String get notifChannelMorningName => 'Citation du matin';

  @override
  String get notifChannelMorningDescription => 'Citation du jour le matin';

  @override
  String get notifChannelDayReminderName => 'Rappel de la journée';

  @override
  String get notifChannelDayReminderDescription =>
      'Rappels pour les petites victoires dans la journée';

  @override
  String get notifChannelTestName => 'Notifications de test';

  @override
  String get notifChannelTestDescription =>
      'Canal pour les notifications de test';

  @override
  String get exportHistory => 'Exporter mon historique';

  @override
  String get exportHistorySubtitle => 'Partager un fichier JSON de vos entrées';

  @override
  String get exportHistoryDone => 'Historique exporté';

  @override
  String get reminderTimesTitle => 'Heures des rappels';

  @override
  String get morningReminderTime => 'Citation du matin';

  @override
  String get eveningReminderTime => 'Rappel du soir';

  @override
  String get reengagementTitle => 'Vous nous manquez';

  @override
  String get reengagementBody =>
      'Ouvrez Silva quand vous pouvez — votre arbre vous attend.';

  @override
  String get analyticsConsentTitle => 'Statistiques';

  @override
  String get analyticsConsentBody =>
      'Aider à améliorer Silva avec des statistiques d\'utilisation anonymes ? Vous pourrez changer cela dans les réglages.';

  @override
  String get analyticsConsentAccept => 'Accepter';

  @override
  String get analyticsConsentDecline => 'Refuser';

  @override
  String get continueWithoutAccount => 'Continuer sans compte';

  @override
  String get linkAccountTitle => 'Sauvegarder mes données';

  @override
  String get linkAccountSubtitle =>
      'Connectez-vous avec Google ou Apple pour synchroniser vos appareils.';

  @override
  String get linkAccountButton => 'Lier un compte';

  @override
  String congratulationsMessage(int count, String pluralSuffix) {
    return 'Bravo ! Vous avez terminé $count victoire$pluralSuffix aujourd\'hui.';
  }

  @override
  String get settingsTitle => 'Paramètres';

  @override
  String get chooseTheme => 'Choisir un thème';

  @override
  String get colors => 'Couleurs';

  @override
  String get seasons => 'Saisons';

  @override
  String get dark => 'Sombre';

  @override
  String get notifications => 'Notifications';

  @override
  String get active => 'Actives';

  @override
  String get inactive => 'Désactivées';

  @override
  String get testNotifications => 'Test Notifications';

  @override
  String get sendTest => 'Envoyer un test';

  @override
  String get about => 'À propos';

  @override
  String get logout => 'Se déconnecter';

  @override
  String get logoutConfirmation => 'Voulez-vous vraiment vous déconnecter ?';

  @override
  String get cancel => 'Annuler';

  @override
  String get close => 'Fermer';

  @override
  String get aboutDescription =>
      'Une application pour vous accompagner dans votre parcours post-partum. Chaque petit pas compte.';

  @override
  String get victoryWater => 'J\'ai bu un grand verre d\'eau';

  @override
  String get victoryShower => 'J\'ai pris ma douche';

  @override
  String get victoryHelp => 'J\'ai demandé de l\'aide';

  @override
  String get victoryMeal => 'J\'ai mangé un repas chaud';

  @override
  String get victoryBreathe => 'J\'ai respiré 1 minute';

  @override
  String get victoryBaby => 'J\'ai posé le bébé 5 min';

  @override
  String get victoryNo => 'J\'ai dit \"Non\"';

  @override
  String get victorySmile => 'J\'ai souri';

  @override
  String get victorySun => 'J\'ai vu le soleil 5 min';

  @override
  String get victoryReminderWater => 'boire un grand verre d\'eau';

  @override
  String get victoryReminderShower => 'prendre votre douche';

  @override
  String get victoryReminderHelp => 'demander de l\'aide';

  @override
  String get victoryReminderMeal => 'manger un repas chaud';

  @override
  String get victoryReminderBreathe => 'respirer 1 minute';

  @override
  String get victoryReminderBaby => 'poser le bébé 5 min';

  @override
  String get victoryReminderNo => 'dire \"Non\"';

  @override
  String get victoryReminderSmile => 'sourire';

  @override
  String get victoryReminderSun => 'voir le soleil 5 min';

  @override
  String get victoryVitamins => 'J\'ai pris mes vitamines';

  @override
  String get victoryWater2L => 'J\'ai bu 2L d\'eau';

  @override
  String get victoryLegs => 'J\'ai surélevé mes jambes';

  @override
  String get victoryBelly => 'J\'ai hydraté mon ventre';

  @override
  String get victoryTalkBaby => 'J\'ai parlé au bébé';

  @override
  String get victoryWalk15 => 'Petite marche (15 min)';

  @override
  String get victoryBreastfeed => 'J\'ai allaité/donné le biberon sereinement';

  @override
  String get victorySleepBaby => 'J\'ai dormi quand bébé dormait';

  @override
  String get victoryScreens => 'Déconnexion écrans (1h)';

  @override
  String get victoryRead => 'J\'ai lu 10 pages';

  @override
  String get victoryTidy => 'J\'ai rangé une pièce';

  @override
  String get victoryMeditate => 'J\'ai médité';

  @override
  String get victoryCallFriend => 'J\'ai appelé un(e) ami(e)';

  @override
  String get victorySnack => 'J\'ai préparé une collation saine';

  @override
  String get victoryResting => 'Je me suis reposé';

  @override
  String get victoryDeepBreath => 'J\'ai respiré profondément';

  @override
  String get victoryBreak => 'J\'ai fait une pause';

  @override
  String get victoryExercise => 'J\'ai fait de l\'exercice';

  @override
  String get victoryMeTime => 'J\'ai pris un moment pour moi';

  @override
  String get victoryReminderVitamins => 'prendre vos vitamines';

  @override
  String get victoryReminderWater2L => 'boire 2L d\'eau';

  @override
  String get victoryReminderLegs => 'surélever vos jambes';

  @override
  String get victoryReminderBelly => 'hydrater votre ventre';

  @override
  String get victoryReminderTalkBaby => 'parler au bébé';

  @override
  String get victoryReminderWalk15 => 'faire une petite marche (15 min)';

  @override
  String get victoryReminderBreastfeed =>
      'allaiter/donner le biberon sereinement';

  @override
  String get victoryReminderSleepBaby => 'dormir quand bébé dort';

  @override
  String get victoryReminderScreens => 'vous déconnecter des écrans (1h)';

  @override
  String get victoryReminderRead => 'lire 10 pages';

  @override
  String get victoryReminderTidy => 'ranger une pièce';

  @override
  String get victoryReminderMeditate => 'méditer';

  @override
  String get victoryReminderCallFriend => 'appeler un(e) ami(e)';

  @override
  String get victoryReminderSnack => 'préparer une collation saine';

  @override
  String get victoryReminderResting => 'vous reposer';

  @override
  String get victoryReminderDeepBreath => 'respirer profondément';

  @override
  String get victoryReminderBreak => 'faire une pause';

  @override
  String get victoryReminderExercise => 'faire de l\'exercice';

  @override
  String get victoryReminderMeTime => 'prendre un moment pour vous';

  @override
  String get today => 'Aujourd\'hui';

  @override
  String get yesterday => 'Hier';

  @override
  String get dayNotFilled => 'Jour non rempli';

  @override
  String get history => 'Historique';

  @override
  String loginError(String error) {
    return 'Erreur de connexion: $error';
  }

  @override
  String get welcomeTitle => 'Bienvenue sur\nSilva';

  @override
  String get welcomeSubtitle => 'Votre espace de sérénité';

  @override
  String get continueWithGoogle => 'Commencer avec Google';

  @override
  String finishDayTitle(String date) {
    return 'Terminer $date';
  }

  @override
  String get howDoYouFeel => 'Comment vous sentez-vous aujourd\'hui ?';

  @override
  String get howWasYourDay => 'Comment s\'est passée votre journée ?';

  @override
  String get wordAboutDay => 'Un mot sur votre journée ?';

  @override
  String get share => 'Partager';

  @override
  String get validate => 'Valider';

  @override
  String get everyStepCounts => 'Chaque petit pas compte 🌱';

  @override
  String get selectMoodError => 'Veuillez sélectionner votre humeur';

  @override
  String get quitWithoutSaving => 'Quitter sans enregistrer ?';

  @override
  String get quitWithoutSavingMessage =>
      'Vous n\'avez pas encore enregistré votre humeur. Êtes-vous sûr de vouloir quitter ?';

  @override
  String get quit => 'Quitter';

  @override
  String shareTitle(String date) {
    return '🌟 Ma journée du $date';
  }

  @override
  String shareVictories(int count, String plural) {
    return '$count victoire$plural accomplie$plural :';
  }

  @override
  String shareMood(String mood) {
    return '💭 Comment je me sens : $mood';
  }

  @override
  String get emotionExhausted => 'Épuisée';

  @override
  String get emotionSad => 'Triste / Débordée';

  @override
  String get emotionAnxious => 'Anxieuse';

  @override
  String get emotionNeutral => 'Bof / Neutre';

  @override
  String get emotionCalm => 'OK / Calme';

  @override
  String get emotionHappy => 'Fière / Joyeuse';

  @override
  String get language => 'Langue';

  @override
  String get systemDefault => 'Système par défaut';

  @override
  String get french => 'Français';

  @override
  String get english => 'English';

  @override
  String get spanish => 'Espagnol';

  @override
  String get notifFinishDay => 'Terminer votre journée';

  @override
  String notifFinishDayBody(String name) {
    return '$name, n\'oubliez pas de terminer votre journée et de noter votre humeur !';
  }

  @override
  String get notifFinishNow => 'Terminer maintenant';

  @override
  String notifGoodMorning(String name) {
    return 'Bonjour $name !';
  }

  @override
  String notifQuoteOfDay(String quote) {
    return 'Votre citation du jour : $quote';
  }

  @override
  String get notifReminder => 'Petit rappel 💚';

  @override
  String notifReminderBody(String name, String victory) {
    return '$name, n\'oubliez pas de $victory';
  }

  @override
  String get notifActionDone => 'J\'ai fait cette action';

  @override
  String treeRegenerated(int days) {
    return 'Arbre régénéré à partir de $days jours d\'historique.';
  }

  @override
  String get treeInfo1 => '• Chaque jour rempli fait pousser l\'arbre 🌱';

  @override
  String get treeInfo2 => '• Les jours positifs font fleurir l\'arbre 🌸';

  @override
  String get treeInfo3 =>
      '• Les jours difficiles peuvent causer des feuilles mortes 🍂';

  @override
  String treeAge(int age) {
    return 'Âge: $age jours';
  }

  @override
  String treeBranches(int count) {
    return 'Branches: $count';
  }

  @override
  String treeLeaves(int count) {
    return 'Feuilles: $count';
  }

  @override
  String treeFlowers(int count) {
    return 'Fleurs: $count';
  }

  @override
  String get treeInfoTitle => 'Mon Arbre';

  @override
  String get treeInfoSubtitle => 'Informations de croissance';

  @override
  String get treeInfoDescription =>
      'Cet arbre représente votre croissance personnelle. Chaque jour que vous complétez, chaque victoire que vous accomplissez, et chaque émotion que vous exprimez contribuent à faire grandir votre arbre unique.';

  @override
  String get treeInfoHowItWorks => 'Comment ça fonctionne';

  @override
  String get treeInfoLeavesTitle => 'Feuilles';

  @override
  String get treeInfoLeavesDescription =>
      'Gagnez des feuilles en complétant vos victoires quotidiennes. Utilisez-les pour décorer votre arbre !';

  @override
  String get treeInfoFlowersTitle => 'Fleurs';

  @override
  String get treeInfoFlowersDescription =>
      'Ajoutez une fleur par jour pour embellir votre arbre. Les fleurs sont gagnées grâce à votre streak quotidien !';

  @override
  String get treeInfoSpecialFlowersTitle => 'Fleurs uniques spéciales';

  @override
  String get treeInfoSpecialFlowersDescription =>
      'Maintenez votre streak pour débloquer des fleurs rares et uniques ! Des fleurs spéciales apparaissent à 3 jours, 7 jours (1 semaine) et 30 jours de streak consécutifs. Chaque étape de votre parcours mérite d\'être célébrée !';

  @override
  String get treeInfoStats => 'Statistiques';

  @override
  String treeInfoStreak(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'jours',
      one: 'jour',
    );
    return 'Streak: $days $_temp0';
  }

  @override
  String get treeInfoTip => 'La régularité est la clé de la croissance !';

  @override
  String get sendFeedback => 'Envoyer un feedback';

  @override
  String get sendFeedbackSubtitle => 'Partagez vos idées et suggestions';

  @override
  String get feedbackEmailSubject => 'Feedback Silva';

  @override
  String get feedbackEmailError => 'Impossible d\'ouvrir le client email';

  @override
  String get thoughtOfTheDay => 'PENSÉE DU JOUR';

  @override
  String get victoryAlreadyCompleted =>
      'Cette victoire est déjà complétée. Vous pouvez la supprimer depuis l\'onglet Historique en glissant vers la gauche ou la droite.';

  @override
  String get statistics => 'Statistiques';

  @override
  String get weekly => 'Hebdomadaire';

  @override
  String get monthly => 'Mensuel';

  @override
  String get victoriesChart => 'Victoires quotidiennes';

  @override
  String get moodTrend => 'Tendance d\'humeur';

  @override
  String get noDataYet => 'Aucune donnée pour le moment';

  @override
  String get startAddingVictories =>
      'Commencez à ajouter des victoires pour voir vos progrès';

  @override
  String get statsOverview => 'Aperçu';

  @override
  String get statsPeriod7 => '7 jours';

  @override
  String get statsPeriod30 => '30 jours';

  @override
  String get statsTotalVictories => 'Victoires totales';

  @override
  String get statsAvgPerDay => 'Moy. / jour';

  @override
  String get statsBestDay => 'Meilleur jour';

  @override
  String get statsAverageMood => 'Humeur moyenne';

  @override
  String get statsActiveDays => 'Jours suivis';

  @override
  String statsActiveDaysValue(int active, int total) {
    return '$active/$total';
  }

  @override
  String get statsMoodDistribution => 'Répartition des humeurs';

  @override
  String get statsTopVictories => 'Tes victoires préférées';

  @override
  String get statsWeekdayPattern => 'Rythme de la semaine';

  @override
  String statsMostProductive(String day) {
    return 'Jour le plus productif : $day';
  }

  @override
  String get statsNoMood => 'Pas encore d\'humeur';

  @override
  String statsVictoriesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count victoires',
      one: '$count victoire',
    );
    return '$_temp0';
  }

  @override
  String statsTimesCompleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fois',
      one: '1 fois',
    );
    return '$_temp0';
  }

  @override
  String get statsInsight => 'Observation';

  @override
  String get statsNoMoodLogged =>
      'Enregistre ton humeur pour voir la répartition';

  @override
  String get statsNoVictoriesLogged => 'Aucune victoire sur cette période';

  @override
  String statsCompletionRate(int percent) {
    return '$percent% des jours';
  }

  @override
  String streakDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'jours',
      one: 'jour',
    );
    return 'Série : $days $_temp0';
  }

  @override
  String wateredStreakFlower(int streak) {
    String _temp0 = intl.Intl.pluralLogic(
      streak,
      locale: localeName,
      other: 'jours',
      one: 'jour',
    );
    return 'Série mise à jour ! Série : $streak $_temp0. +1 Fleur !';
  }

  @override
  String get alreadyAddedFlowerToday =>
      'Fleur déjà ajoutée aujourd\'hui ! Revenez demain.';

  @override
  String get noLeavesAvailable =>
      'Aucune feuille disponible. Accomplissez des victoires pour gagner des feuilles !';

  @override
  String alreadyFlowerAvailableIn(int hours, int minutes) {
    return 'Fleur déjà ajoutée ! Disponible dans ${hours}h et ${minutes}min';
  }

  @override
  String alreadyFlowerAvailableInMinutes(int minutes) {
    return 'Fleur déjà ajoutée ! Disponible dans ${minutes}min';
  }

  @override
  String get leafButton => 'Feuille';

  @override
  String get flowerButton => 'Fleur';

  @override
  String get waterDone => 'Fait';

  @override
  String get resetTreeTitle => 'Réinitialiser l\'arbre';

  @override
  String get resetTreeConfirm =>
      'Réinitialiser l\'arbre à l\'âge 10 sans feuilles ni fleurs ?';

  @override
  String get reset => 'Réinitialiser';

  @override
  String get resetTooltip => 'Réinitialiser';

  @override
  String get treeInfoTooltip => 'Infos arbre';

  @override
  String get appleSignInComingSoon => 'Connexion Apple bientôt disponible !';

  @override
  String get continueWithApple => 'Commencer avec Apple';

  @override
  String get termsOfService =>
      'En continuant, vous acceptez nos conditions d\'utilisation';

  @override
  String get testNotificationsSent => 'Notifications de test envoyées !';

  @override
  String get soundEffects => 'Effets sonores';

  @override
  String get hapticFeedback => 'Retour haptique';

  @override
  String get enabled => 'Activé';

  @override
  String get specialFlowerUnlocked =>
      'Vous avez débloqué une fleur spéciale ! 🌸';

  @override
  String get category => 'Parcours';

  @override
  String get selectCategory => 'Choisir un parcours';

  @override
  String get categoryChanged => 'Parcours mis à jour';

  @override
  String get categoryChangedMessage =>
      'Vos victoires d\'aujourd\'hui ont été mises à jour selon votre nouveau parcours.';

  @override
  String get categoryFutureMamanName => 'Future Maman';

  @override
  String get categoryNouvelleMamanName => 'Nouvelle Maman';

  @override
  String get categorySereniteQuotidienneName => 'Sérénité Quotidienne';

  @override
  String get categoryFutureMamanDescription =>
      'Parcours de bien-être et de sérénité spécifiquement conçu pour accompagner les femmes enceintes tout au long de leur grossesse.';

  @override
  String get categoryNouvelleMamanDescription =>
      'Un soutien quotidien pour les nouvelles mamans, axé sur la récupération, le repos et la reconnaissance des petites victoires après l\'accouchement.';

  @override
  String get categorySereniteQuotidienneDescription =>
      'Un guide pour cultiver le calme et l\'équilibre au jour le jour, adapté à toute personne cherchant à améliorer son bien-être général.';

  @override
  String get loadingHistory => 'Chargement de l\'historique...';

  @override
  String get onboardingTitle =>
      'Où en êtes-vous dans votre cycle de sérénité ?';

  @override
  String get onboardingSubtitle =>
      'Choisissez le parcours qui vous correspond le mieux.';

  @override
  String get onboardingContinue => 'Commencer';

  @override
  String get notifPrimerTitle => 'Rappels bienveillants';

  @override
  String get notifPrimerBody =>
      'Silva peut vous envoyer une citation du matin et un petit rappel le soir pour clôturer votre journée. Vous pourrez modifier cela à tout moment dans les réglages.';

  @override
  String get notifPrimerEnable => 'Activer les rappels';

  @override
  String get notifPrimerLater => 'Plus tard';

  @override
  String get noHistoryYet => 'Aucun historique pour le moment';

  @override
  String get shareTreeText => 'Mon arbre de croissance 🌳✨ #Silva';

  @override
  String get shareThoughtText => 'Une pensée pour toi ✨ #Silva';

  @override
  String get deleteVictoryTitle => 'Supprimer cette victoire ?';

  @override
  String get deleteVictoryMessage => 'Cette action est irréversible.';

  @override
  String get delete => 'Supprimer';

  @override
  String shareErrorWithMessage(String message) {
    return 'Erreur lors du partage : $message';
  }

  @override
  String genericErrorWithMessage(String message) {
    return 'Erreur : $message';
  }

  @override
  String get deleteAccount => 'Supprimer mon compte';

  @override
  String get deleteAccountWarning =>
      'Toutes vos données (arbre, historique, paramètres) seront effacées définitivement. Cette action est irréversible.';

  @override
  String get deleteAccountConfirm => 'Supprimer définitivement';

  @override
  String get deleteAccountDone => 'Votre compte a été supprimé.';

  @override
  String get deleteAccountFailedReauth =>
      'Merci de vous reconnecter pour confirmer la suppression du compte.';

  @override
  String get privacyPolicy => 'Politique de confidentialité';

  @override
  String get termsOfServiceTitle => 'Conditions d\'utilisation';

  @override
  String get privacyPolicyUrl => 'https://silva-app.github.io/privacy';

  @override
  String get termsOfServiceUrl => 'https://silva-app.github.io/terms';
}
