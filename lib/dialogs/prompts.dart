import 'package:flutter/material.dart';

import '../theme.dart';
import 'form_shell.dart';

/// Demande le prénom de l'utilisateur (toujours facultatif, y compris au premier
/// lancement, conformément à la politique de confidentialité).
Future<String?> askUserName(
  BuildContext context, {
  String? initialValue,
  bool firstLaunch = false,
}) {
  return showDialog<String>(
    context: context,
    barrierDismissible: true,
    builder: (_) => _UserNameDialog(initialValue: initialValue, firstLaunch: firstLaunch),
  );
}

class _UserNameDialog extends StatefulWidget {
  const _UserNameDialog({this.initialValue, required this.firstLaunch});

  final String? initialValue;
  final bool firstLaunch;

  @override
  State<_UserNameDialog> createState() => _UserNameDialogState();
}

class _UserNameDialogState extends State<_UserNameDialog> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      if (widget.firstLaunch) {
        closeDialog(context);
        return;
      }
      setState(() => _error = 'Indique ton prénom ou appuie sur Annuler.');
      return;
    }
    closeDialog(context, name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.shell,
      shape: dialogShape,
      title: Text(widget.firstLaunch ? 'Bienvenue' : 'Ton prénom'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.firstLaunch ? 'Comment tu t’appelles ? (facultatif)' : 'Ce prénom s’affiche sur l’accueil.'),
        const SizedBox(height: 14),
        TextField(
          controller: _controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: fieldDecoration('Ton prénom').copyWith(errorText: _error),
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onSubmitted: (_) => _submit(),
        ),
      ]),
      actions: [
        TextButton(
          onPressed: () => closeDialog(context),
          child: Text(widget.firstLaunch ? 'Passer' : 'Annuler', style: TextStyle(color: Colors.grey.shade400)),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.signature,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: Text(widget.firstLaunch ? 'Continuer' : 'Enregistrer'),
        ),
      ],
    );
  }
}

/// Ce que l'utilisateur décide quand le coffre enregistré est illisible.
enum VaultRecovery { retry, restoreLocalBackup, restoreBackup, startEmpty }

/// Annonce que le coffre n'a pas pu être lu et laisse l'utilisateur décider.
/// La fenêtre ne se ferme pas sans réponse : tant qu'il n'a pas choisi, rien
/// n'est écrit par-dessus le coffre existant. [hasLocalBackup] ajoute la
/// restauration de la sauvegarde chiffrée qui se trouve sur ce téléphone.
Future<VaultRecovery> askVaultRecovery(BuildContext context, {bool hasLocalBackup = false}) async {
  final choice = await showDialog<VaultRecovery>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => PopScope(
      canPop: false,
      child: AlertDialog(
        backgroundColor: AppColors.shell,
        shape: dialogShape,
        title: const Text('Coffre illisible'),
        content: Text(
          'Vaulti n’arrive pas à lire ou à retrouver ton coffre sur ce téléphone. '
          'Il n’écrit rien tant que tu n’as pas choisi.\n\n'
          '${hasLocalBackup ? 'Une sauvegarde chiffrée de ce téléphone est disponible : tu peux la restaurer avec ton mot de passe de sauvegarde. ' : ''}'
          'Tu peux réessayer, importer une sauvegarde chiffrée, ou repartir d’un coffre vide : '
          'le coffre illisible serait alors remplacé.',
          style: TextStyle(color: Colors.grey.shade400, fontSize: 13.5, height: 1.4),
        ),
        // Les choix sont empilés, à pleine largeur : leurs libellés sont longs et ne tiennent pas côte à côte.
        actions: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                onPressed: () => closeDialog(ctx, VaultRecovery.retry),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.signature,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Réessayer'),
              ),
              if (hasLocalBackup)
                TextButton(
                  onPressed: () => closeDialog(ctx, VaultRecovery.restoreLocalBackup),
                  child: const Text('Restaurer la sauvegarde de ce téléphone', textAlign: TextAlign.center),
                ),
              TextButton(
                onPressed: () => closeDialog(ctx, VaultRecovery.restoreBackup),
                child: const Text('Importer une sauvegarde', textAlign: TextAlign.center),
              ),
              TextButton(
                onPressed: () => closeDialog(ctx, VaultRecovery.startEmpty),
                child: Text('Repartir d’un coffre vide', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade400)),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  // Sans réponse (ne devrait pas arriver), on réessaie : le choix le moins destructeur.
  return choice ?? VaultRecovery.retry;
}

/// Confirmation avant une suppression.
Future<bool> confirmDelete(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.shell,
      shape: dialogShape,
      contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.warning.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(Icons.delete_outline, color: AppColors.warning, size: 24),
        ),
        const SizedBox(height: 18),
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(
          message,
          style: TextStyle(color: Colors.grey.shade400, fontSize: 13.5, height: 1.4),
        ),
      ]),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: AppColors.border),
            ),
          ),
          child: const Text('Annuler', style: TextStyle(color: Colors.white)),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.warning,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: const Text('Supprimer', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
