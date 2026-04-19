import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:silva/l10n/app_localizations.dart';

/// Smoke test that exercises the localization pipeline without booting
/// Firebase. We render a tiny scaffold that pulls a known string from
/// `AppLocalizations` so future tests can drop in alongside it.
///
/// `LoginScreen` is intentionally not pumped here: it constructs an
/// `AuthService()` in its state initializer, which in turn touches
/// `FirebaseAuth.instance` and crashes without `Firebase.initializeApp`.
/// Adding a Firebase test mock can be done in a follow-up that needs it.
void main() {
  testWidgets('English localization resolves welcome string', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        locale: Locale('en'),
        home: _LocalizedProbe(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Start with Google'), findsOneWidget);
  });
}

class _LocalizedProbe extends StatelessWidget {
  const _LocalizedProbe();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Text(AppLocalizations.of(context)!.continueWithGoogle),
      ),
    );
  }
}
