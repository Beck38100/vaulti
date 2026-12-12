import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vaulti/main.dart';
import 'package:vaulti/screens/home_screen.dart';
import 'package:vaulti/screens/lock_screen.dart';
import 'package:vaulti/secure_clipboard.dart';
import 'package:vaulti/theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    ClipboardWiper.instance.reset();
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(const MethodChannel('vaulti/secure_clipboard'), null);
    messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    messenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/local_auth'), null);
    messenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), null);
  });

  test('clearIfOurs sur Android n’écrase jamais le presse-papiers d’une autre appli en cas d’erreur canal', () async {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var flutterClipboardOverwritten = false;

    messenger.setMockMethodCallHandler(
      const MethodChannel('vaulti/secure_clipboard'),
      (call) async => throw PlatformException(code: 'unavailable'),
    );
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') flutterClipboardOverwritten = true;
      return null;
    });

    final cleared = await const SecureClipboard().clearIfOurs();

    expect(cleared, isFalse);
    expect(flutterClipboardOverwritten, isFalse);
  });

  testWidgets('si l’effacement à 45 s échoue en arrière-plan, il est retenté au retour au premier plan',
      (tester) async {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var inBackground = false;
    var cleared = false;
    String? copiedText;

    FlutterSecureStorage.setMockInitialValues({
      'user_name': 'Alice',
      'auto_lock_seconds': '300',
      'vault_data': '{"folders":[],"entries":[{"id":"1","type":"password","title":"Banque","user":"alice","pass":"Secret!"}]}',
    });
    messenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (call) async => null);
    messenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/local_auth'), (call) async => true);
    messenger.setMockMethodCallHandler(const MethodChannel('vaulti/secure_clipboard'), (call) async {
      if (call.method == 'copy') {
        copiedText = (call.arguments as Map)['text'] as String?;
        return null;
      }
      if (call.method == 'clearIfOurs') {
        if (inBackground) return false; // Android 10+ refuse l'accès presse-papiers en arrière-plan
        cleared = true;
        return true;
      }
      return null;
    });

    await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: const HomeScreen()));
    await tester.pumpAndSettle();

    // Ouvre l'onglet Mots de passe (icône clé) puis copie le mot de passe.
    await tester.tap(find.byTooltip('Mots de passe'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.more_vert).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copier le mot de passe'));
    await tester.pumpAndSettle();

    expect(copiedText, 'Secret!');

    // Passage en arrière-plan pendant 50 s : le délai de 45 s expire mais Android refuse l'effacement.
    inBackground = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 50));

    expect(cleared, isFalse);

    // Retour au premier plan : Vaulti doit retenter et réussir l'effacement.
    inBackground = false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(cleared, isTrue);
  });

  testWidgets('un verrouillage avant les 45 s n’annule pas l’effacement du presse-papiers', (tester) async {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var cleared = false;

    FlutterSecureStorage.setMockInitialValues({
      'user_name': 'Alice',
      'auto_lock_seconds': '300',
      'vault_data': '{"folders":[],"entries":[{"id":"1","type":"password","title":"Banque","user":"alice","pass":"Secret!"}]}',
    });
    messenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (call) async => null);
    messenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/local_auth'), (call) async => true);
    messenger.setMockMethodCallHandler(const MethodChannel('vaulti/secure_clipboard'), (call) async {
      if (call.method == 'copy') return null;
      if (call.method == 'clearIfOurs') {
        cleared = true;
        return true;
      }
      return null;
    });

    await tester.pumpWidget(const VaultiApp());
    await tester.pumpAndSettle();

    // Déverrouillé via local_auth mocké -> HomeScreen affiché.
    expect(find.byType(HomeScreen), findsOneWidget);

    await tester.tap(find.byTooltip('Mots de passe'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.more_vert).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copier le mot de passe'));
    await tester.pumpAndSettle();

    // Verrouillage manuel immédiat (avant les 45 s) : local_auth renvoie false pour rester sur LockScreen.
    messenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/local_auth'), (call) async => false);
    await tester.tap(find.byIcon(Icons.lock_outline).first);
    await tester.pumpAndSettle();

    expect(find.byType(LockScreen), findsOneWidget);

    // 50 s plus tard sur LockScreen : le presse-papiers doit tout de même avoir été vidé.
    await tester.pump(const Duration(seconds: 50));
    expect(cleared, isTrue);
  });
}
