import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vaulti/screens/tabs/settings_tab.dart';

import 'helpers.dart';

void main() {
  testWidgets('les réglages affichent un lien cliquable vers la politique de confidentialité', (tester) async {
    tester.view.physicalSize = const Size(400, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    Uri? openedUri;
    await tester.pumpWidget(wrap(SettingsTab(
      session: fakeSession(),
      openExternalUrl: (uri) async {
        openedUri = uri;
        return true;
      },
    )));
    await tester.pumpAndSettle();

    expect(find.text('Politique de confidentialité'), findsOneWidget);
    expect(find.textContaining('aucune donnée'), findsOneWidget);

    await tester.tap(find.text('Politique de confidentialité'));
    await tester.pumpAndSettle();

    expect(openedUri, Uri.parse('https://beck38100.github.io/vaulti/vaulti/'));
  });

  testWidgets('un échec d’ouverture de la politique affiche un message clair', (tester) async {
    tester.view.physicalSize = const Size(400, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrap(SettingsTab(
      session: fakeSession(),
      openExternalUrl: (_) async => false,
    )));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Politique de confidentialité'));
    await tester.pumpAndSettle();

    expect(find.text('Impossible d’ouvrir la politique de confidentialité.'), findsOneWidget);
  });

  testWidgets('une exception lors de l’ouverture de la politique affiche un message neutre sans planter',
      (tester) async {
    tester.view.physicalSize = const Size(400, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrap(SettingsTab(
      session: fakeSession(),
      openExternalUrl: (_) async => throw PlatformException(code: 'launch_failed', message: 'détail technique'),
    )));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Politique de confidentialité'));
    await tester.pumpAndSettle();

    expect(find.text('Impossible d’ouvrir la politique de confidentialité.'), findsOneWidget);
    expect(find.textContaining('détail technique'), findsNothing);
  });
}
