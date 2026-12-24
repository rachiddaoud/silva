import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../services/auth_service.dart';
import '../services/preferences_service.dart';
import '../services/analytics_service.dart';
import '../services/database_service.dart';
import '../l10n/app_localizations.dart';
import 'legal_document_screen.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback onLoginSuccess;

  const LoginScreen({
    super.key,
    required this.onLoginSuccess,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthService _authService = AuthService();
  bool _isLoading = false;

  String _classifyAuthError(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'network-request-failed':
          return 'network_error';
        case 'too-many-requests':
          return 'rate_limited';
        case 'invalid-credential':
        case 'account-exists-with-different-credential':
          return 'credential_error';
        case 'user-disabled':
          return 'user_disabled';
        default:
          break;
      }
    }

    if (error is GoogleSignInException) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        return 'user_cancelled';
      }
      return 'unknown_error';
    }

    if (error is PlatformException) {
      final code = error.code.toLowerCase();
      if (code == 'sign_in_canceled' ||
          code == 'user_canceled' ||
          code == 'canceled' ||
          code == 'cancelled') {
        return 'user_cancelled';
      }
      if (code.contains('network') || code == 'io_exception') {
        return 'network_error';
      }
    }

    final normalized = error.toString().toLowerCase();
    if (normalized.contains('network') ||
        normalized.contains('socket') ||
        normalized.contains('timeout')) {
      return 'network_error';
    }
    return 'unknown_error';
  }

  String _authErrorLine(String fr, String en, String es) {
    final locale = Localizations.localeOf(context).languageCode;
    if (locale == 'fr') return fr;
    if (locale == 'es') return es;
    return en;
  }

  String _friendlyAuthErrorMessage(Object error) {
    final category = _classifyAuthError(error);

    switch (category) {
      case 'user_cancelled':
        return _authErrorLine(
          "Connexion annulee. Vous pouvez reessayer quand vous voulez.",
          "Sign-in was canceled. You can try again anytime.",
          "Inicio de sesión cancelado. Puedes intentarlo cuando quieras.",
        );
      case 'network_error':
        return _authErrorLine(
          "Impossible de se connecter. Verifiez votre connexion et reessayez.",
          "Couldn't connect right now. Check your connection and try again.",
          "No se pudo conectar. Comprueba tu conexión e inténtalo de nuevo.",
        );
      case 'rate_limited':
        return _authErrorLine(
          "Trop de tentatives. Merci de patienter un instant avant de reessayer.",
          "Too many attempts. Please wait a moment and try again.",
          "Demasiados intentos. Espera un momento e inténtalo de nuevo.",
        );
      case 'credential_error':
        return _authErrorLine(
          "Cette methode de connexion est indisponible pour le moment.",
          "This sign-in method is unavailable right now.",
          "Este método de inicio de sesión no está disponible ahora.",
        );
      case 'user_disabled':
        return _authErrorLine(
          "Ce compte n'est plus disponible. Contactez le support si besoin.",
          "This account is no longer available. Contact support if you need help.",
          "Esta cuenta ya no está disponible. Contacta con soporte si lo necesitas.",
        );
      case 'unknown_error':
      default:
        return _authErrorLine(
          "La connexion a echoue. Merci de reessayer.",
          "Sign-in failed. Please try again.",
          "No se pudo iniciar sesión. Inténtalo de nuevo.",
        );
    }
  }

  Future<void> _showAuthSnackBar(String message) async {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleAnonymousSignIn() async {
    await AnalyticsService.instance.logEvent(
      name: AnalyticsEvents.loginAttempt,
      parameters: {AnalyticsParams.provider: 'anonymous'},
    );
    setState(() => _isLoading = true);
    try {
      await _authService.signInAnonymously();
      await PreferencesService.setOnboardingComplete(true);
      await AnalyticsService.instance.logEvent(
        name: AnalyticsEvents.loginSuccess,
        parameters: {AnalyticsParams.provider: 'anonymous'},
      );
      if (mounted) {
        widget.onLoginSuccess();
      }
    } catch (e) {
      await AnalyticsService.instance.logEvent(
        name: AnalyticsEvents.loginFailure,
        parameters: {
          AnalyticsParams.provider: 'anonymous',
          AnalyticsParams.errorCode: _classifyAuthError(e),
        },
      );
      if (mounted) {
        await _showAuthSnackBar(_friendlyAuthErrorMessage(e));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleGoogleSignIn() async {
    // Track login attempt
    await AnalyticsService.instance.logEvent(
      name: AnalyticsEvents.loginAttempt,
      parameters: {AnalyticsParams.provider: 'google'},
    );

    setState(() {
      _isLoading = true;
    });

    try {
      final userCredential = await _authService.signInWithGoogle();

      if (userCredential == null || userCredential.user == null) {
        await AnalyticsService.instance.logEvent(
          name: AnalyticsEvents.loginFailure,
          parameters: {
            AnalyticsParams.provider: 'google',
            AnalyticsParams.errorCode: 'incomplete_sign_in',
          },
        );
        if (mounted) {
          await _showAuthSnackBar(
            _authErrorLine(
              "La connexion n'a pas abouti. Merci de reessayer.",
              "Sign-in did not complete. Please try again.",
              "El inicio de sesión no se completó. Inténtalo de nuevo.",
            ),
          );
        }
        return;
      }

      final user = userCredential.user!;
      if (user.displayName != null) {
        await PreferencesService.setUserName(user.displayName!);
      }
      await PreferencesService.setOnboardingComplete(true);

      // Track successful login
      await AnalyticsService.instance.logEvent(
        name: AnalyticsEvents.loginSuccess,
        parameters: {AnalyticsParams.provider: 'google'},
      );

      final DatabaseService db = DatabaseService();
      final category = await db.getUserCategory(user.uid);

      if (category != null) {
        await PreferencesService.setAppCategory(category);
      }

      if (mounted) {
        widget.onLoginSuccess();
      }
    } catch (e) {
      final errorCategory = _classifyAuthError(e);

      // Track login failure
      await AnalyticsService.instance.logEvent(
        name: AnalyticsEvents.loginFailure,
        parameters: {
          AnalyticsParams.provider: 'google',
          AnalyticsParams.errorCode: errorCategory,
        },
      );

      if (mounted) {
        await _showAuthSnackBar(_friendlyAuthErrorMessage(e));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _handleAppleSignIn() async {
    // Track login attempt
    await AnalyticsService.instance.logEvent(
      name: AnalyticsEvents.loginAttempt,
      parameters: {AnalyticsParams.provider: 'apple'},
    );

    setState(() {
      _isLoading = true;
    });

    try {
      final userCredential = await _authService.signInWithApple();

      if (userCredential == null || userCredential.user == null) {
        await AnalyticsService.instance.logEvent(
          name: AnalyticsEvents.loginFailure,
          parameters: {
            AnalyticsParams.provider: 'apple',
            AnalyticsParams.errorCode: 'incomplete_sign_in',
          },
        );
        if (mounted) {
          await _showAuthSnackBar(
            _authErrorLine(
              "La connexion n'a pas abouti. Merci de reessayer.",
              "Sign-in did not complete. Please try again.",
              "El inicio de sesión no se completó. Inténtalo de nuevo.",
            ),
          );
        }
        return;
      }

      final user = userCredential.user!;
      if (user.displayName != null) {
        await PreferencesService.setUserName(user.displayName!);
      }
      await PreferencesService.setOnboardingComplete(true);

      await AnalyticsService.instance.logEvent(
        name: AnalyticsEvents.loginSuccess,
        parameters: {AnalyticsParams.provider: 'apple'},
      );

      final DatabaseService db = DatabaseService();
      final category = await db.getUserCategory(user.uid);

      if (category != null) {
        await PreferencesService.setAppCategory(category);
      }

      if (mounted) {
        widget.onLoginSuccess();
      }
    } catch (e) {
      final errorCategory = _classifyAuthError(e);

      // Track login failure
      await AnalyticsService.instance.logEvent(
        name: AnalyticsEvents.loginFailure,
        parameters: {
          AnalyticsParams.provider: 'apple',
          AnalyticsParams.errorCode: errorCategory,
        },
      );

      if (mounted) {
        await _showAuthSnackBar(_friendlyAuthErrorMessage(e));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 40),
                // Welcome Text
                Text(
                  AppLocalizations.of(context)!.welcomeTitle,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF2D3436),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  AppLocalizations.of(context)!.welcomeSubtitle,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: const Color(0xFF636E72),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 48),

                // Main Image
                Container(
                  constraints: const BoxConstraints(maxHeight: 300),
                  child: Image.asset(
                    'assets/doodles/login.jpg',
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      Icons.image_not_supported_rounded,
                      size: 64,
                      color: theme.colorScheme.primary.withValues(alpha: 0.5),
                    ),
                  ),
                ),
                const SizedBox(height: 48),
                
                // Buttons
                if (_isLoading)
                  const Center(child: CircularProgressIndicator())
                else ...[
                  // Google Button
                  SizedBox(
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: _handleGoogleSignIn,
                      icon: Image.asset(
                        'assets/icons/google_g.png',
                        height: 24,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(Icons.login),
                      ),
                      label: Text(
                        AppLocalizations.of(context)!.continueWithGoogle,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFF1F2F6),
                        foregroundColor: const Color(0xFF2D3436),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Apple Button (Placeholder)
                  SizedBox(
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: _handleAppleSignIn,
                      icon: const Icon(Icons.apple, size: 28, color: Colors.white),
                      label: Text(
                        AppLocalizations.of(context)!.continueWithApple,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: _isLoading ? null : _handleAnonymousSignIn,
                    child: Text(
                      AppLocalizations.of(context)!.continueWithoutAccount,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: const Color(0xFF636E72),
                      ),
                    ),
                  ),
                ],
                
                const SizedBox(height: 24),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const LegalDocumentScreen(
                            type: LegalDocumentType.privacy,
                          ),
                        ),
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        AppLocalizations.of(context)!.privacyPolicy,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF636E72),
                          fontSize: 12,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                    Text(
                      ' • ',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: const Color(0xFFB2BEC3),
                        fontSize: 12,
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const LegalDocumentScreen(
                            type: LegalDocumentType.terms,
                          ),
                        ),
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        AppLocalizations.of(context)!.termsOfServiceTitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF636E72),
                          fontSize: 12,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

