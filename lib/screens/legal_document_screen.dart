import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

enum LegalDocumentType { privacy, terms }

class LegalDocumentScreen extends StatelessWidget {
  final LegalDocumentType type;

  const LegalDocumentScreen({
    super.key,
    required this.type,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final title = type == LegalDocumentType.privacy
        ? l10n.privacyPolicy
        : l10n.termsOfServiceTitle;
    final body = _contentFor(
      languageCode: Localizations.localeOf(context).languageCode,
      type: type,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Text(
            body,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5),
          ),
        ),
      ),
    );
  }

  String _contentFor({
    required String languageCode,
    required LegalDocumentType type,
  }) {
    if (type == LegalDocumentType.privacy) {
      if (languageCode == 'fr') return _privacyFr;
      if (languageCode == 'es') return _privacyEs;
      return _privacyEn;
    }
    if (languageCode == 'fr') return _termsFr;
    if (languageCode == 'es') return _termsEs;
    return _termsEn;
  }
}

const String _privacyEn = '''
Silva Privacy Policy

Last updated: 2026-04-25

Silva is a wellness application. We collect and process only the data needed to provide core features:
- account identifier from Firebase Authentication
- daily entries (mood, victories, optional notes)
- preferences (language, theme, reminder settings)
- optional analytics events (if enabled)

How data is used:
- to save and sync your history across devices
- to generate your progress visuals and reminders
- to improve app quality and stability

We do not sell personal data.

You can:
- export your history from Settings
- disable analytics in Settings
- delete your account and app data in Settings

Data is processed through Firebase services used by Silva.

For support requests, use the feedback action inside the app.
''';

const String _termsEn = '''
Silva Terms of Service

Last updated: 2026-04-25

Silva provides wellbeing support content and daily tracking tools. Silva is not a medical service and does not replace professional advice, diagnosis, or treatment.

By using Silva, you agree to:
- use the app lawfully and respectfully
- not attempt to abuse, reverse engineer, or disrupt service functionality

Account and content:
- you are responsible for your account access
- you own your personal entries and can export or delete them

Service changes:
- features may evolve over time to improve reliability and safety

Liability:
- Silva is provided "as is" without guarantees of uninterrupted availability
- in all cases, seek professional healthcare support when needed

If you do not agree with these terms, discontinue use of the app.
''';

const String _privacyFr = '''
Politique de confidentialité Silva

Dernière mise à jour : 2026-04-25

Silva est une application de bien-être. Nous collectons et traitons uniquement les données nécessaires aux fonctionnalités principales :
- identifiant de compte via Firebase Authentication
- entrées quotidiennes (humeur, victoires, notes facultatives)
- préférences (langue, thème, rappels)
- événements d'analytics facultatifs (si activés)

Utilisation des données :
- sauvegarder et synchroniser votre historique
- générer vos visuels de progression et rappels
- améliorer la qualité et la stabilité de l'app

Nous ne vendons pas vos données personnelles.

Vous pouvez :
- exporter votre historique depuis les réglages
- désactiver les analytics dans les réglages
- supprimer votre compte et vos données dans les réglages

Les données sont traitées via les services Firebase utilisés par Silva.

Pour l'assistance, utilisez l'action de feedback dans l'application.
''';

const String _termsFr = '''
Conditions d'utilisation Silva

Dernière mise à jour : 2026-04-25

Silva propose du contenu de bien-être et des outils de suivi quotidien. Silva n'est pas un service médical et ne remplace pas un avis, un diagnostic ou un traitement professionnel.

En utilisant Silva, vous acceptez de :
- utiliser l'application de manière légale et respectueuse
- ne pas tenter d'abuser, rétroconcevoir ou perturber le service

Compte et contenu :
- vous êtes responsable de l'accès à votre compte
- vous restez propriétaire de vos entrées, exportables et supprimables

Évolution du service :
- les fonctionnalités peuvent évoluer pour améliorer fiabilité et sécurité

Responsabilité :
- Silva est fourni "tel quel", sans garantie de disponibilité continue
- en cas de besoin, consultez un professionnel de santé

Si vous n'acceptez pas ces conditions, cessez d'utiliser l'application.
''';

const String _privacyEs = '''
Política de privacidad de Silva

Última actualización: 2026-04-25

Silva es una aplicación de bienestar. Recopilamos y tratamos solo los datos necesarios para las funciones principales:
- identificador de cuenta de Firebase Authentication
- registros diarios (estado de ánimo, victorias, notas opcionales)
- preferencias (idioma, tema, recordatorios)
- eventos analíticos opcionales (si están activados)

Uso de los datos:
- guardar y sincronizar tu historial entre dispositivos
- generar tus visualizaciones de progreso y recordatorios
- mejorar la calidad y estabilidad de la app

No vendemos datos personales.

Puedes:
- exportar tu historial desde Ajustes
- desactivar analíticas en Ajustes
- eliminar tu cuenta y datos desde Ajustes

Los datos se procesan mediante los servicios Firebase utilizados por Silva.

Para soporte, usa la opción de feedback dentro de la app.
''';

const String _termsEs = '''
Términos de uso de Silva

Última actualización: 2026-04-25

Silva ofrece contenido de bienestar y herramientas de seguimiento diario. Silva no es un servicio médico y no sustituye asesoramiento, diagnóstico ni tratamiento profesional.

Al usar Silva, aceptas:
- usar la app de forma legal y respetuosa
- no intentar abusar, descompilar ni interrumpir el servicio

Cuenta y contenido:
- eres responsable del acceso a tu cuenta
- eres titular de tus registros y puedes exportarlos o eliminarlos

Cambios del servicio:
- las funciones pueden evolucionar para mejorar fiabilidad y seguridad

Responsabilidad:
- Silva se proporciona "tal cual", sin garantía de disponibilidad continua
- cuando sea necesario, consulta a un profesional de la salud

Si no aceptas estos términos, deja de usar la aplicación.
''';
