import 'package:flutter/material.dart';

import '../backup_crypto.dart';
import '../password_strength.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'form_shell.dart';

/// Choix du mot de passe qui protégera les sauvegardes.
///
/// Il est saisi deux fois : une faute de frappe rendrait la sauvegarde
/// définitivement illisible, sans aucun moyen de la récupérer. [isChange]
/// adapte l'avertissement : une sauvegarde déjà exportée manuellement reste
/// verrouillée par l'ancien mot de passe, pas le nouveau.
Future<String?> askNewPassphrase(BuildContext context, {bool isChange = false}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _NewPassphraseDialog(isChange: isChange),
  );
}

class _NewPassphraseDialog extends StatefulWidget {
  const _NewPassphraseDialog({required this.isChange});

  final bool isChange;

  @override
  State<_NewPassphraseDialog> createState() => _NewPassphraseDialogState();
}

class _NewPassphraseDialogState extends State<_NewPassphraseDialog> {
  final _firstCtrl = TextEditingController();
  final _secondCtrl = TextEditingController();
  String? _error;
  var _visible = false;

  @override
  void dispose() {
    _firstCtrl.dispose();
    _secondCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _firstCtrl.text;
    // Un fichier de sauvegarde peut être attaqué hors ligne, sans limite
    // d'essais : un mot de passe faible annulerait tout le chiffrement.
    final strength = evaluatePassword(value);
    if (strength.isWeak) {
      setState(() => _error = 'Trop faible pour protéger une sauvegarde. ${strength.hint}.');
      return;
    }
    if (value.length < BackupCrypto.minPassphraseLength) {
      setState(
        () => _error = 'Au moins ${BackupCrypto.minPassphraseLength} caractères pour protéger une sauvegarde.',
      );
      return;
    }
    if (value != _secondCtrl.text) {
      setState(() => _error = 'Les deux saisies ne correspondent pas.');
      return;
    }
    closeDialog(context, value);
  }

  @override
  Widget build(BuildContext context) {
    return VaultFormDialog(
      icon: Icons.shield_outlined,
      accent: AppColors.security,
      title: widget.isChange ? 'Nouveau mot de passe de sauvegarde' : 'Mot de passe de sauvegarde',
      subtitle: 'Il protège tes sauvegardes',
      submitLabel: 'Enregistrer',
      onSubmit: _submit,
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.warningBackground,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(children: [
            const Icon(Icons.warning_amber_rounded, color: AppColors.warning, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.isChange
                    ? 'Note-le ailleurs. Une sauvegarde déjà exportée manuellement reste '
                        'verrouillée par l’ancien mot de passe, pas celui-ci — et si tu '
                        'oublies ce nouveau, tes futures sauvegardes seront définitivement '
                        'illisibles.'
                    : 'Note-le ailleurs. Si tu l’oublies, tes sauvegardes seront '
                        'définitivement illisibles : personne ne peut les déverrouiller, '
                        'moi non plus.',
                style: const TextStyle(color: AppColors.warningText, fontSize: 12.5, height: 1.35),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 18),
        const FormLabel('Mot de passe'),
        TextField(
          controller: _firstCtrl,
          autofocus: true,
          obscureText: !_visible,
          decoration: fieldDecoration('Au moins ${BackupCrypto.minPassphraseLength} caractères', accent: AppColors.security)
              .copyWith(
            errorText: _error,
            suffixIcon: IconButton(
              tooltip: _visible ? 'Masquer' : 'Afficher',
              icon: Icon(_visible ? Icons.visibility_off_outlined : Icons.visibility_outlined),
              onPressed: () => setState(() => _visible = !_visible),
            ),
          ),
          // Reconstruit à chaque frappe pour que la jauge suive la saisie.
          onChanged: (_) => setState(() => _error = null),
        ),
        const SizedBox(height: 10),
        PasswordStrengthBar(password: _firstCtrl.text),
        const SizedBox(height: 16),
        const FormLabel('Confirmation'),
        TextField(
          controller: _secondCtrl,
          obscureText: !_visible,
          decoration: fieldDecoration('Saisis-le une seconde fois', accent: AppColors.security),
          onSubmitted: (_) => _submit(),
        ),
      ]),
    );
  }
}

/// Demande le mot de passe de sauvegarde pour ouvrir une sauvegarde existante.
Future<String?> askPassphrase(BuildContext context, {required String message, String? errorText}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _PassphraseDialog(message: message, errorText: errorText),
  );
}

class _PassphraseDialog extends StatefulWidget {
  const _PassphraseDialog({required this.message, this.errorText});

  final String message;
  final String? errorText;

  @override
  State<_PassphraseDialog> createState() => _PassphraseDialogState();
}

class _PassphraseDialogState extends State<_PassphraseDialog> {
  final _controller = TextEditingController();
  late String? _error = widget.errorText;
  var _visible = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_controller.text.isEmpty) {
      setState(() => _error = 'Saisis ton mot de passe de sauvegarde.');
      return;
    }
    closeDialog(context, _controller.text);
  }

  @override
  Widget build(BuildContext context) {
    return VaultFormDialog(
      icon: Icons.lock_open_outlined,
      accent: AppColors.security,
      title: 'Mot de passe de sauvegarde',
      subtitle: widget.message,
      submitLabel: 'Déverrouiller',
      onSubmit: _submit,
      child: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: TextField(
          controller: _controller,
          autofocus: true,
          obscureText: !_visible,
          decoration: fieldDecoration('Ton mot de passe de sauvegarde', accent: AppColors.security).copyWith(
            errorText: _error,
            suffixIcon: IconButton(
              tooltip: _visible ? 'Masquer' : 'Afficher',
              icon: Icon(_visible ? Icons.visibility_off_outlined : Icons.visibility_outlined),
              onPressed: () => setState(() => _visible = !_visible),
            ),
          ),
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onSubmitted: (_) => _submit(),
        ),
      ),
    );
  }
}

/// Que faire d'une sauvegarde importée quand le coffre n'est pas vide.
enum ImportMode { replace, merge }

Future<ImportMode?> askImportMode(BuildContext context, {required int folders, required int entries}) {
  return showDialog<ImportMode>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.shell,
      shape: dialogShape,
      title: const Text('Sauvegarde ouverte'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
          'Elle contient $entries fiche${entries == 1 ? '' : 's'} '
          'et $folders dossier${folders == 1 ? '' : 's'}.',
          style: TextStyle(color: Colors.grey.shade300),
        ),
        const SizedBox(height: 14),
        Text(
          'Ton coffre actuel n’est pas vide : que veux-tu en faire ?',
          style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
        ),
      ]),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, ImportMode.merge),
          child: const Text('Ajouter au coffre'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, ImportMode.replace),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.warning,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: const Text('Tout remplacer'),
        ),
      ],
    ),
  );
}
