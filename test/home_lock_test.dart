import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vaulti/screens/home_screen.dart';
import 'package:vaulti/screens/lock_screen.dart';
import 'package:vaulti/theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({
      'user_name': 'Alice',
      'auto_lock_seconds': '0',
      'vault_data': '{"folders":[],"entries":[{"id":"1","type":"password","title":"Banque","user":"alice","pass":"x"}]}',
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/local_auth'),
      (call) async => false,
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/local_auth'),
      null,
    );
  });

  testWidgets('le verrouillage automatique retire HomeScreen même si un menu modal est ouvert', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: const HomeScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Hello Alice'), findsOneWidget);

    // Ouvre le menu « + » : une route modale est empilée au-dessus de HomeScreen.
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(find.text('Ajouter dans le coffre'), findsOneWidget);

    // Passage en arrière-plan puis retour : déclenche le verrouillage automatique.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.byType(LockScreen), findsOneWidget);
    // HomeScreen doit avoir disparu de la pile : impossible de revenir dessus par « Retour ».
    expect(find.byType(HomeScreen, skipOffstage: false), findsNothing);
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    expect(nav.canPop(), isFalse);
  });

  testWidgets('verrouiller pendant la saisie dans un dialogue avec focus ne lève aucune exception', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: const HomeScreen()));
    await tester.pumpAndSettle();

    // Ouvre le menu « + » puis le dialogue « Nouveau dossier » (TextField autofocus).
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Créer un dossier'));
    await tester.pumpAndSettle();

    expect(find.text('Nouveau dossier'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Banque');
    await tester.pump();
    expect(FocusManager.instance.primaryFocus, isNotNull);

    // Passage en arrière-plan puis retour pendant que le champ a le focus.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    // Pompe plusieurs trames pour laisser l'animation de sortie et les callbacks post-frame tourner.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(LockScreen), findsOneWidget);
    expect(find.byType(HomeScreen, skipOffstage: false), findsNothing);
    expect(tester.state<NavigatorState>(find.byType(Navigator)).canPop(), isFalse);
  });

  testWidgets('LockScreen bloque le geste ou bouton Retour système (PopScope)', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: const LockScreen()));
    await tester.pumpAndSettle();

    final popScope = find.descendant(of: find.byType(LockScreen), matching: find.byType(PopScope));
    expect(popScope, findsOneWidget);
    expect(tester.widget<PopScope>(popScope).canPop, isFalse);
  });
}
