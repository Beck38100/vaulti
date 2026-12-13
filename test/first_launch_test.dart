import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vaulti/screens/home_screen.dart';
import 'package:vaulti/theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // Aucun accès disque réel pendant ce test d'interface.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => null,
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      null,
    );
  });

  Future<void> pumpHome(WidgetTester tester, {Key? key}) async {
    await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: HomeScreen(key: key)));
    await tester.pumpAndSettle();
  }

  testWidgets('au premier lancement, le prénom est facultatif et passer ne redemande pas au lancement suivant',
      (tester) async {
    FlutterSecureStorage.setMockInitialValues({});

    await pumpHome(tester);

    // Présentation de la version gratuite.
    expect(find.text('Version gratuite'), findsOneWidget);
    await tester.tap(find.text('Compris'));
    await tester.pumpAndSettle();

    // Dialogue prénom : doit proposer de passer sans rien saisir.
    expect(find.text('Bienvenue'), findsOneWidget);
    expect(find.text('Passer'), findsOneWidget);

    await tester.tap(find.text('Passer'));
    await tester.pumpAndSettle();

    // Accueil accessible sans prénom renseigné.
    expect(find.text('Bienvenue'), findsNothing);
    expect(find.text('Hello !'), findsOneWidget);

    // Relance de l'écran : ne redemande ni l'intro ni le prénom.
    await pumpHome(tester, key: const ValueKey('relaunch'));

    expect(find.text('Version gratuite'), findsNothing);
    expect(find.text('Bienvenue'), findsNothing);
    expect(find.text('Hello !'), findsOneWidget);
  });

  testWidgets('au premier lancement, saisir un prénom l’enregistre et l’affiche', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});

    await pumpHome(tester);

    await tester.tap(find.text('Compris'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, 'Camille');
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();

    expect(find.text('Hello Camille'), findsOneWidget);
  });

  testWidgets('un utilisateur déjà installé sans drapeau onboarding_done garde son prénom et son coffre sans intro',
      (tester) async {
    FlutterSecureStorage.setMockInitialValues({
      'user_name': 'Alice',
      'vault_data': '{"folders":[],"entries":[{"id":"1","type":"password","title":"Banque","user":"alice","pass":"x"}]}',
    });

    await pumpHome(tester);

    expect(find.text('Version gratuite'), findsNothing);
    expect(find.text('Bienvenue'), findsNothing);
    expect(find.text('Hello Alice'), findsOneWidget);

    await tester.tap(find.byTooltip('Mots de passe'));
    await tester.pumpAndSettle();
    expect(find.text('Banque'), findsOneWidget);
  });
}
