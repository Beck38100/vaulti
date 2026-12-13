import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Copie d'un mot de passe dans le presse-papiers, côté Android.
///
/// `Clipboard.setData` ne marque pas le contenu comme sensible : Android 13 et
/// suivants affichent alors le mot de passe en clair dans l'aperçu du
/// presse-papiers, et les claviers le conservent dans leur historique — ce qui
/// annulerait l'effet de FLAG_SECURE. Le canal natif pose le drapeau qui
/// l'en empêche, et vide le presse-papiers sans avoir à le relire.
class SecureClipboard {
  const SecureClipboard();

  static const _channel = MethodChannel('vaulti/secure_clipboard');

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Copie [text] en le signalant comme sensible quand la plateforme le permet.
  Future<void> copy(String text) async {
    if (_isAndroid) {
      try {
        await _channel.invokeMethod<void>('copy', {'text': text});
        return;
      } on PlatformException {
        // Copie impossible côté natif : on retombe sur le presse-papiers de
        // Flutter, sans le drapeau, plutôt que de ne rien copier du tout.
      } on MissingPluginException {
        // Ancienne version installée sans le canal natif.
      }
    }
    await Clipboard.setData(ClipboardData(text: text));
  }

  /// Vide le presse-papiers s'il contient encore une copie faite par Vaulti.
  ///
  /// Renvoie faux si l'utilisateur a copié autre chose entre-temps (ou si le
  /// canal natif Android échoue) : son contenu à lui ne doit jamais être effacé.
  /// Le côté natif reconnaît ses propres copies à leur libellé, sans lire le
  /// contenu : relire le presse-papiers d'une autre application déclencherait
  /// une notification système inutile.
  Future<bool> clearIfOurs() async {
    if (_isAndroid) {
      try {
        return await _channel.invokeMethod<bool>('clearIfOurs') ?? false;
      } on PlatformException {
        return false;
      } on MissingPluginException {
        return false;
      }
    }
    await Clipboard.setData(const ClipboardData(text: ''));
    return true;
  }

  /// Indique si la fenêtre Android détient actuellement le focus (requis
  /// depuis Android 10 pour accéder au presse-papiers).
  Future<bool> hasWindowFocus() async {
    if (_isAndroid) {
      try {
        return await _channel.invokeMethod<bool>('hasWindowFocus') ?? true;
      } on PlatformException {
        return true;
      } on MissingPluginException {
        return true;
      }
    }
    return true;
  }

  /// Écoute la notification native de retour du focus sur la fenêtre Android.
  static void setOnWindowFocusGained(VoidCallback? callback) {
    if (callback == null) {
      _channel.setMethodCallHandler(null);
      return;
    }
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onWindowFocusGained') callback();
    });
  }
}

/// Planifie l'effacement différé (45 s) d'un mot de passe copié, indépendamment
/// du cycle de vie de l'écran principal.
///
/// Trois garanties :
/// - verrouiller le coffre avant les 45 s n'annule pas l'effacement ;
/// - un compteur de génération empêche un effacement en cours d'annuler le
///   délai d'une nouvelle copie plus récente ;
/// - si l'échéance tombe hors premier plan ou sans focus fenêtre (Android 10+,
///   par exemple pendant la fenêtre biométrique), l'échéance est conservée pour
///   réessayer dès que la fenêtre récupère le focus.
class ClipboardWiper {
  ClipboardWiper({
    this.clipboard = const SecureClipboard(),
    this.delay = defaultDelay,
  });

  static const defaultDelay = Duration(seconds: 45);

  /// Instance partagée par l'application (survit au remplacement de HomeScreen).
  static final instance = ClipboardWiper();

  final SecureClipboard clipboard;
  final Duration delay;

  Timer? _timer;
  DateTime? _dueAt;
  bool _expired = false;
  int _generation = 0;

  bool get _isForeground {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == null || state == AppLifecycleState.resumed;
  }

  Future<void> copyAndSchedule(String text) async {
    final gen = ++_generation;
    _timer?.cancel();
    _timer = null;
    _expired = false;
    await clipboard.copy(text);
    if (gen != _generation) return;

    _dueAt = DateTime.now().add(delay);
    _timer = Timer(delay, () {
      if (gen != _generation) return;
      _expired = true;
      wipeIfDue();
    });
  }

  /// Vide le presse-papiers si le délai de 45 s est écoulé.
  Future<bool> wipeIfDue() async {
    final gen = _generation;
    final dueAt = _dueAt;
    if (dueAt == null) return false;
    if (!_expired && DateTime.now().isBefore(dueAt)) return false;

    final hasFocus = _isForeground && await clipboard.hasWindowFocus();
    if (gen != _generation) return false;

    final cleared = await clipboard.clearIfOurs();
    if (gen != _generation) return false;

    if (cleared || hasFocus) {
      _timer?.cancel();
      _timer = null;
      _dueAt = null;
      _expired = false;
    }
    return cleared;
  }

  /// Annule tout effacement en attente (utile entre deux tests).
  void reset() {
    _generation++;
    _timer?.cancel();
    _timer = null;
    _dueAt = null;
    _expired = false;
  }
}
