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
}

/// Planifie l'effacement différé (45 s) d'un mot de passe copié, indépendamment
/// du cycle de vie de l'écran principal.
///
/// Deux garanties :
/// - verrouiller le coffre avant les 45 s n'annule pas l'effacement ;
/// - si l'échéance tombe pendant que Vaulti est en arrière-plan (où Android 10+
///   refuse l'accès au presse-papiers), l'échéance est conservée pour réessayer
///   dès le retour au premier plan (y compris sur l'écran verrouillé).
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

  bool get _isForeground {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == null || state == AppLifecycleState.resumed;
  }

  Future<void> copyAndSchedule(String text) async {
    await clipboard.copy(text);
    _timer?.cancel();
    _expired = false;
    _dueAt = DateTime.now().add(delay);
    _timer = Timer(delay, () {
      _expired = true;
      wipeIfDue();
    });
  }

  /// Vide le presse-papiers si le délai de 45 s est écoulé.
  Future<bool> wipeIfDue() async {
    final dueAt = _dueAt;
    if (dueAt == null) return false;
    if (!_expired && DateTime.now().isBefore(dueAt)) return false;

    final foreground = _isForeground;
    final cleared = await clipboard.clearIfOurs();
    if (cleared || foreground) {
      _timer?.cancel();
      _timer = null;
      _dueAt = null;
      _expired = false;
    }
    return cleared;
  }

  /// Annule tout effacement en attente (utile entre deux tests).
  void reset() {
    _timer?.cancel();
    _timer = null;
    _dueAt = null;
    _expired = false;
  }
}
