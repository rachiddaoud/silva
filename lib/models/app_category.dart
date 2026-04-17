import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

enum AppCategory {
  futureMaman,
  nouvelleMaman,
  sereniteQuotidienne;

  /// Default (French) display name. Prefer [localizedName] whenever a
  /// BuildContext is available — this is only used as a fallback for logging
  /// and analytics where no context exists.
  String get displayName {
    switch (this) {
      case AppCategory.futureMaman:
        return 'Future Maman';
      case AppCategory.nouvelleMaman:
        return 'Nouvelle Maman';
      case AppCategory.sereniteQuotidienne:
        return 'Sérénité Quotidienne';
    }
  }

  /// Default (French) description. Use [localizedDescription] in the UI.
  String get description {
    switch (this) {
      case AppCategory.futureMaman:
        return 'Parcours de bien-être et de sérénité spécifiquement conçu pour accompagner les femmes enceintes tout au long de leur grossesse.';
      case AppCategory.nouvelleMaman:
        return 'Un soutien quotidien pour les nouvelles mamans, axé sur la récupération, le repos et la reconnaissance des petites victoires après l\'accouchement.';
      case AppCategory.sereniteQuotidienne:
        return 'Un guide pour cultiver le calme et l\'équilibre au jour le jour, adapté à toute personne cherchant à améliorer son bien-être général.';
    }
  }

  String localizedName(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    switch (this) {
      case AppCategory.futureMaman:
        return l10n.categoryFutureMamanName;
      case AppCategory.nouvelleMaman:
        return l10n.categoryNouvelleMamanName;
      case AppCategory.sereniteQuotidienne:
        return l10n.categorySereniteQuotidienneName;
    }
  }

  String localizedDescription(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    switch (this) {
      case AppCategory.futureMaman:
        return l10n.categoryFutureMamanDescription;
      case AppCategory.nouvelleMaman:
        return l10n.categoryNouvelleMamanDescription;
      case AppCategory.sereniteQuotidienne:
        return l10n.categorySereniteQuotidienneDescription;
    }
  }

  String get assetPath {
    switch (this) {
      case AppCategory.futureMaman:
        return 'assets/doodles/enceinte.png';
      case AppCategory.nouvelleMaman:
        return 'assets/doodles/maman.png';
      case AppCategory.sereniteQuotidienne:
        return 'assets/doodles/yoga.png';
    }
  }

  Color get color {
    switch (this) {
      case AppCategory.futureMaman:
        return const Color(0xFFFFF5E1); // Pale Yellow
      case AppCategory.nouvelleMaman:
        return const Color(0xFFE1F5FE); // Pale Blue
      case AppCategory.sereniteQuotidienne:
        return const Color(0xFFE8F5E9); // Pale Mint Green
    }
  }
}
