import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../premium.dart';
import '../../theme.dart';
import '../../vault_repository.dart';
import '../../widgets/common.dart';
import '../vault_session.dart';

/// Formulaire de retour (Google Forms, hors de l'app) : pas de compte ni de
/// serveur côté Vaulti, juste un lien ouvert dans le navigateur.
const _feedbackFormUrl =
    'https://docs.google.com/forms/d/e/1FAIpQLSfiu4KGpa3-G1V_9z4MwnwxMzWbNwSZ1NOT7K8eqciV5NXgxQ/viewform';

/// Politique de confidentialité publiée (GitHub Pages), ouverte dans le navigateur.
const _privacyPolicyUrl = 'https://beck38100.github.io/vaulti/vaulti/';

/// Réglages de l'application : profil et protection du coffre.
class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key, required this.session, this.openExternalUrl});

  final VaultSession session;
  final Future<bool> Function(Uri uri)? openExternalUrl;

  Future<void> _openUrl(BuildContext context, String url, String failureMessage) async {
    final uri = Uri.parse(url);
    final opener = openExternalUrl ?? (u) => launchUrl(u, mode: LaunchMode.externalApplication);
    bool opened;
    try {
      opened = await opener(uri);
    } catch (_) {
      opened = false;
    }
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(appSnackBar(failureMessage, isWarning: true));
    }
  }

  Future<void> _chooseAutoLock(BuildContext context) async {
    final chosen = await showDialog<AutoLockDelay>(
      context: context,
      builder: (ctx) => SimpleDialog(
        backgroundColor: AppColors.shell,
        shape: dialogShape,
        title: const Text('Verrouillage automatique'),
        children: [
          RadioGroup<AutoLockDelay>(
            groupValue: session.autoLockDelay,
            onChanged: (value) => Navigator.pop(ctx, value),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: AutoLockDelay.values
                  .map((delay) => RadioListTile<AutoLockDelay>(
                        value: delay,
                        activeColor: AppColors.signature,
                        title: Text(delay.label),
                      ))
                  .toList(),
            ),
          ),
        ],
      ),
    );
    if (chosen != null) session.onAutoLockChanged(chosen);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      children: [
        const SectionHeader(
          title: 'Réglages',
          subtitle: 'Ton profil et la protection du coffre',
          color: AppColors.settings,
        ),
        const SizedBox(height: 20),
        _SettingsGroup(children: [
          ListTile(
            leading: const Icon(Icons.person_outline, color: AppColors.signature),
            title: const Text('Ton prénom'),
            subtitle: Text(session.userName ?? 'Non renseigné'),
            trailing: const Icon(Icons.edit_outlined, size: 20),
            onTap: session.onRenameUser,
          ),
        ]),
        const SizedBox(height: 14),
        _SettingsGroup(children: [
          const ListTile(
            leading: Icon(Icons.fingerprint, color: AppColors.security),
            title: Text('Empreinte ou code'),
            subtitle: Text('Demandé à l’ouverture du coffre et avant chaque révélation'),
          ),
          ListTile(
            leading: const Icon(Icons.lock_clock_outlined, color: AppColors.signature),
            title: const Text('Verrouillage automatique'),
            subtitle: Text(session.autoLockDelay.label),
            trailing: const Icon(Icons.chevron_right, size: 20),
            onTap: () => _chooseAutoLock(context),
          ),
          SwitchListTile(
            value: session.screenProtection,
            onChanged: session.onScreenProtectionChanged,
            activeThumbColor: AppColors.signature,
            secondary: const Icon(Icons.screenshot_outlined, color: AppColors.signature),
            title: const Text('Bloquer les captures d’écran'),
            subtitle: const Text('Masque aussi le coffre dans les applis récentes'),
          ),
        ]),
        const SizedBox(height: 14),
        _SettingsGroup(children: [
          ListTile(
            leading: Icon(
              session.hasBackupPassphrase ? Icons.shield_outlined : Icons.shield_outlined,
              color: session.hasBackupPassphrase ? AppColors.security : AppColors.warning,
            ),
            title: const Text('Mot de passe de sauvegarde'),
            subtitle: Text(
              session.hasBackupPassphrase
                  ? 'Tes sauvegardes sont protégées'
                  : 'À définir : sans lui, aucune sauvegarde n’est possible',
            ),
            trailing: const Icon(Icons.chevron_right, size: 20),
            onTap: session.onConfigureBackup,
          ),
          ListTile(
            leading: const Icon(Icons.upload_file_outlined, color: AppColors.signature),
            title: const Text('Exporter une sauvegarde'),
            subtitle: const Text('Enregistrer une copie chiffrée où tu veux'),
            onTap: session.onExportBackup,
          ),
          ListTile(
            leading: const Icon(Icons.download_outlined, color: AppColors.signature),
            title: const Text('Importer une sauvegarde'),
            subtitle: const Text('Restaurer un coffre depuis un fichier'),
            onTap: session.onImportBackup,
          ),
        ]),
        const SizedBox(height: 14),
        _PremiumSection(session: session),
        const SizedBox(height: 14),
        _SettingsGroup(children: [
          ListTile(
            leading: const Icon(Icons.chat_bubble_outline, color: AppColors.signature),
            title: const Text('Donner mon avis'),
            subtitle: const Text('Un formulaire rapide, deux minutes'),
            trailing: const Icon(Icons.open_in_new, size: 18),
            onTap: () => _openUrl(context, _feedbackFormUrl, 'Impossible d’ouvrir le formulaire.'),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined, color: AppColors.signature),
            title: const Text('Politique de confidentialité'),
            subtitle: const Text('Consulter la politique en ligne'),
            trailing: const Icon(Icons.open_in_new, size: 18),
            onTap: () => _openUrl(context, _privacyPolicyUrl, 'Impossible d’ouvrir la politique de confidentialité.'),
          ),
        ]),
        const SizedBox(height: 22),
        Text('Confidentialité', style: TextStyle(color: Colors.grey.shade400, fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Text(
          'Vaulti ne collecte aucune donnée. Tes mots de passe restent chiffrés sur ton téléphone. '
          'L’achat Premium est géré par Google Play.',
          style: TextStyle(color: Colors.grey.shade500, fontSize: 12.5, height: 1.4),
        ),
      ],
    );
  }
}

/// Un groupe de réglages apparentés, réuni dans une seule carte à bordure
/// fine plutôt que séparé par des traits — même langage visuel que le reste
/// de l'app.
class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: cardShape(),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }
}

/// Statut Premium et suivi de la version gratuite.
class _PremiumSection extends StatelessWidget {
  const _PremiumSection({required this.session});

  final VaultSession session;

  @override
  Widget build(BuildContext context) {
    if (session.isPremium) {
      return _SettingsGroup(children: [
        ListTile(
          leading: const Icon(Icons.workspace_premium_outlined, color: AppColors.signature),
          title: const Text('Premium actif'),
          subtitle: const Text('Aucune limite de dossiers, mots de passe ou notes'),
        ),
      ]);
    }

    final usage = session.premiumUsage;
    return _SettingsGroup(children: [
      const ListTile(
        leading: Icon(Icons.workspace_premium_outlined, color: AppColors.signature),
        title: Text('Version gratuite'),
        subtitle: Text('Achat unique pour lever ces limites, sans abonnement'),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(children: [
          _UsageRow(label: 'Dossiers', color: AppColors.folder, used: usage.folderCount, max: PremiumLimits.maxFolders),
          const SizedBox(height: 12),
          _UsageRow(label: 'Mots de passe', color: AppColors.password, used: usage.passwordCount, max: PremiumLimits.maxPasswords),
          const SizedBox(height: 12),
          _UsageRow(label: 'Notes', color: AppColors.note, used: usage.noteCount, max: PremiumLimits.maxNotes),
        ]),
      ),
      const SizedBox(height: 16),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: FilledButton(
          onPressed: session.purchaseInProgress ? null : session.onBuyPremium,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.signature,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(46),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: session.purchaseInProgress
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                )
              : const Text('Passer à Premium'),
        ),
      ),
      const SizedBox(height: 6),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: TextButton(
          onPressed: session.purchaseInProgress ? null : session.onRestorePurchase,
          child: Text('Restaurer mon achat', style: TextStyle(color: Colors.grey.shade400)),
        ),
      ),
      const SizedBox(height: 12),
    ]);
  }
}

class _UsageRow extends StatelessWidget {
  const _UsageRow({required this.label, required this.color, required this.used, required this.max});

  final String label;
  final Color color;
  final int used;
  final int max;

  @override
  Widget build(BuildContext context) {
    final ratio = max == 0 ? 0.0 : (used / max).clamp(0.0, 1.0);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text(label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
        const Spacer(),
        Text('$used / $max', style: TextStyle(color: Colors.grey.shade500, fontSize: 12.5)),
      ]),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
          value: ratio,
          minHeight: 5,
          backgroundColor: AppColors.track,
          valueColor: AlwaysStoppedAnimation(color),
        ),
      ),
    ]);
  }
}
