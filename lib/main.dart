import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'screens/lock_screen.dart';
import 'secure_clipboard.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const VaultiApp());
}

class VaultiApp extends StatefulWidget {
  const VaultiApp({super.key});

  @override
  State<VaultiApp> createState() => _VaultiAppState();
}

class _VaultiAppState extends State<VaultiApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SecureClipboard.setOnWindowFocusGained(ClipboardWiper.instance.wipeIfDue);
  }

  @override
  void dispose() {
    SecureClipboard.setOnWindowFocusGained(null);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Au retour au premier plan (même sur l'écran verrouillé), retente
    // l'effacement du presse-papiers s'il a expiré en arrière-plan.
    if (state == AppLifecycleState.resumed) {
      ClipboardWiper.instance.wipeIfDue();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vaulti',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      // Le Web sert d'aperçu de développement : il n'y a pas de biométrie,
      // on ouvre donc directement le coffre.
      home: kIsWeb ? const HomeScreen() : const LockScreen(),
    );
  }
}
