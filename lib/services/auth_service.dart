import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'database_service.dart';
import 'analytics_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static const String _googleServerClientId =
      '174370766580-h345ostpe267pl0ambdkte3jji6c8btn.apps.googleusercontent.com';

  static bool _googleSignInInitialized = false;

  /// Initialize the GoogleSignIn singleton once per process. Safe to call more
  /// than once: subsequent calls are no-ops. Should be invoked at app startup
  /// so the sign-in button doesn't block on a cold init.
  static Future<void> initializeGoogleSignIn() async {
    if (_googleSignInInitialized) return;
    await GoogleSignIn.instance.initialize(
      serverClientId: _googleServerClientId,
    );
    _googleSignInInitialized = true;
  }

  // Stream to listen to auth state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Sign in with Google
  Future<UserCredential?> signInWithGoogle() async {
    try {
      await initializeGoogleSignIn();

      final GoogleSignInAccount googleUser =
          await GoogleSignIn.instance.authenticate();

      // Obtain the auth details from the request
      final GoogleSignInAuthentication googleAuth = googleUser.authentication;
      final String? idToken = googleAuth.idToken;
      if (idToken == null || idToken.isEmpty) {
        debugPrint('Google sign-in: missing idToken (check SHA keys / server client id).');
        throw FirebaseAuthException(
          code: 'invalid-credential',
          message: 'Google sign-in returned no ID token.',
        );
      }

      // Create a new credential (only idToken is available in google_sign_in 7.2.0)
      final OAuthCredential credential = GoogleAuthProvider.credential(
        idToken: idToken,
      );

      // Once signed in, return the UserCredential
      final userCredential = await _auth.signInWithCredential(credential);
      
      if (userCredential.user != null) {
        final dbService = DatabaseService();
        // Create fake history if it doesn't exist (new user)
        await dbService.createFakeHistory(userCredential.user!.uid);
        // Ensure yesterday exists
        await dbService.ensureYesterdayExists(userCredential.user!.uid);
      }

      return userCredential;
    } on GoogleSignInException catch (e) {
      // Do not swallow as null: Play/Google often surface config issues as
      // "canceled"; the UI must show a friendly message instead of failing silently.
      if (e.code == GoogleSignInExceptionCode.canceled) {
        debugPrint('Google sign-in canceled: ${e.description ?? e.code}');
      } else {
        debugPrint('Google sign-in exception: ${e.code} ${e.description ?? ''}');
      }
      rethrow;
    } catch (e) {
      debugPrint('Error signing in with Google: $e');
      rethrow;
    }
  }

  // Sign in with Apple
  Future<UserCredential?> signInWithApple() async {
    try {
      final rawNonce = _generateNonce();
      final nonce = sha256.convert(utf8.encode(rawNonce)).toString();

      final appleIdCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: nonce,
      );

      final OAuthCredential credential = OAuthProvider('apple.com').credential(
        idToken: appleIdCredential.identityToken,
        accessToken: appleIdCredential.authorizationCode,
        rawNonce: rawNonce,
      );

      final userCredential = await _auth.signInWithCredential(credential);

      if (userCredential.user != null) {
        // Handle name update for new users as Apple only sends it once
        if (userCredential.additionalUserInfo?.isNewUser == true) {
          if (appleIdCredential.givenName != null) {
            String displayName = appleIdCredential.givenName!;
            if (appleIdCredential.familyName != null) {
              displayName += ' ${appleIdCredential.familyName}';
            }
            await userCredential.user!.updateDisplayName(displayName);
            await userCredential.user!.reload();
          }
        }

        final dbService = DatabaseService();
        // Create fake history if it doesn't exist (new user)
        await dbService.createFakeHistory(userCredential.user!.uid);
        // Ensure yesterday exists
        await dbService.ensureYesterdayExists(userCredential.user!.uid);
      }

      return userCredential;
    } catch (e) {
      debugPrint('Error signing in with Apple: $e');
      rethrow;
    }
  }

  /// Guest mode: Firebase anonymous auth. [linkWithGoogleForCurrentUser] keeps the same UID.
  Future<UserCredential> signInAnonymously() async {
    final cred = await _auth.signInAnonymously();
    final user = cred.user;
    if (user != null) {
      final dbService = DatabaseService();
      await dbService.createFakeHistory(user.uid);
      await dbService.ensureYesterdayExists(user.uid);
    }
    return cred;
  }

  /// Links the current anonymous user to Google (UID unchanged; data preserved).
  Future<UserCredential> linkWithGoogleForCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null || !user.isAnonymous) {
      throw FirebaseAuthException(
        code: 'invalid-user',
        message: 'No anonymous user to link.',
      );
    }
    await initializeGoogleSignIn();
    final GoogleSignInAccount googleUser =
        await GoogleSignIn.instance.authenticate();
    final GoogleSignInAuthentication googleAuth = googleUser.authentication;
    final String? idToken = googleAuth.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw FirebaseAuthException(
        code: 'invalid-credential',
        message: 'Google sign-in returned no ID token.',
      );
    }
    final credential = GoogleAuthProvider.credential(idToken: idToken);
    return user.linkWithCredential(credential);
  }

  String _generateNonce([int length = 32]) {
    const charset = '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(length, (_) => charset[random.nextInt(charset.length)]).join();
  }

  /// Permanently deletes the currently signed-in Firebase Auth user.
  ///
  /// Firebase requires a recent login for `user.delete()`. If the cached
  /// credential is too old, it throws `requires-recent-login`; we catch it,
  /// transparently re-authenticate via the original provider (Google or
  /// Apple), then retry. The caller is responsible for first wiping the
  /// user's Firestore data — once Auth is gone, security rules block any
  /// further writes.
  Future<void> deleteCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'No signed-in user to delete.',
      );
    }

    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      if (e.code != 'requires-recent-login') rethrow;
      await _reauthenticate(user);
      await user.delete();
    }

    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // best-effort; the account is already gone server-side.
    }
    await AnalyticsService.instance.setUserId(null);
  }

  Future<void> _reauthenticate(User user) async {
    final providerIds = user.providerData.map((p) => p.providerId).toSet();

    if (providerIds.contains('google.com')) {
      await initializeGoogleSignIn();
      final googleUser = await GoogleSignIn.instance.authenticate();
      final googleAuth = googleUser.authentication;
      final idToken = googleAuth.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw FirebaseAuthException(
          code: 'invalid-credential',
          message: 'Google reauthentication returned no ID token.',
        );
      }
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      await user.reauthenticateWithCredential(credential);
      return;
    }

    if (providerIds.contains('apple.com')) {
      final rawNonce = _generateNonce();
      final nonce = sha256.convert(utf8.encode(rawNonce)).toString();
      final appleIdCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: nonce,
      );
      final credential = OAuthProvider('apple.com').credential(
        idToken: appleIdCredential.identityToken,
        accessToken: appleIdCredential.authorizationCode,
        rawNonce: rawNonce,
      );
      await user.reauthenticateWithCredential(credential);
      return;
    }

    throw FirebaseAuthException(
      code: 'unsupported-provider',
      message: 'Cannot reauthenticate provider: ${providerIds.join(',')}',
    );
  }

  // Sign out
  Future<void> signOut() async {
    try {
      // Track logout before signing out
      await AnalyticsService.instance.logEvent(
        name: AnalyticsEvents.logout,
      );
      
      await GoogleSignIn.instance.signOut();
      await _auth.signOut();
      
      // Clear analytics user ID
      await AnalyticsService.instance.setUserId(null);
    } catch (e) {
      debugPrint('Error signing out: $e');
      rethrow;
    }
  }
}
