import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'form_shell.dart';

/// Ce que l'utilisateur a saisi dans un formulaire de fiche.
class EntryDraft {
  const EntryDraft({
    required this.title,
    required this.folderId,
    this.identifier = '',
    this.password = '',
    this.comment = '',
  });

  final String title;

  /// Dossier de destination choisi dans le formulaire ('' = racine du coffre).
  final String folderId;

  final String identifier;
  final String password;
  final String comment;
}

/// Champ affichant le dossier de destination et permettant d'en changer.
class _FolderField extends StatelessWidget {
  const _FolderField({required this.path, required this.accent, required this.onTap});

  final String path;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: InputDecorator(
        decoration: fieldDecoration('Dossier', accent: accent).copyWith(
          suffixIcon: const Icon(Icons.unfold_more, size: 20),
        ),
        child: Text(path, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}

/// Formulaire d'une fiche mot de passe (création et modification).
Future<EntryDraft?> showPasswordForm(
  BuildContext context, {
  VaultEntry? existing,
  required String initialFolderId,
  required String Function(String? folderId) folderPathOf,
  required Future<String?> Function() chooseFolder,
}) {
  return showDialog<EntryDraft>(
    context: context,
    builder: (_) => _PasswordFormDialog(
      existing: existing,
      initialFolderId: initialFolderId,
      folderPathOf: folderPathOf,
      chooseFolder: chooseFolder,
    ),
  );
}

class _PasswordFormDialog extends StatefulWidget {
  const _PasswordFormDialog({
    this.existing,
    required this.initialFolderId,
    required this.folderPathOf,
    required this.chooseFolder,
  });

  final VaultEntry? existing;
  final String initialFolderId;
  final String Function(String? folderId) folderPathOf;
  final Future<String?> Function() chooseFolder;

  @override
  State<_PasswordFormDialog> createState() => _PasswordFormDialogState();
}

class _PasswordFormDialogState extends State<_PasswordFormDialog> {
  late String _folderId;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _userCtrl;
  late final TextEditingController _passCtrl;
  late final TextEditingController _commentCtrl;
  var _showPassword = false;
  String? _titleError;
  String? _passwordError;

  @override
  void initState() {
    super.initState();
    _folderId = widget.initialFolderId;
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _userCtrl = TextEditingController(text: widget.existing?.identifier ?? '');
    _passCtrl = TextEditingController(text: widget.existing?.password ?? '');
    _commentCtrl = TextEditingController(text: widget.existing?.comment ?? '');
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    _commentCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _titleCtrl.text.trim();
    // Chaque champ manquant est signalé à sa place, plutôt que de laisser
    // le bouton sans effet.
    setState(() {
      _titleError = title.isEmpty ? 'Donne un nom à cette fiche.' : null;
      _passwordError = _passCtrl.text.isEmpty ? 'Saisis le mot de passe à conserver.' : null;
    });
    if (title.isEmpty || _passCtrl.text.isEmpty) return;
    closeDialog(
      context,
      EntryDraft(
        title: title,
        folderId: _folderId,
        identifier: _userCtrl.text.trim(),
        password: _passCtrl.text,
        comment: _commentCtrl.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return VaultFormDialog(
      icon: Icons.key_outlined,
      accent: AppColors.password,
      title: widget.existing == null ? 'Nouvelle fiche' : 'Modifier la fiche',
      submitLabel: 'Enregistrer',
      onSubmit: _submit,
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 8),
        const FormLabel('Nom de la fiche'),
        TextField(
          controller: _titleCtrl,
          textCapitalization: TextCapitalization.sentences,
          decoration: fieldDecoration('Ex. Assurance auto', accent: AppColors.password).copyWith(errorText: _titleError),
          onChanged: (_) {
            if (_titleError != null) setState(() => _titleError = null);
          },
        ),
        const SizedBox(height: 16),
        const FormLabel('Dossier'),
        _FolderField(
          path: widget.folderPathOf(_folderId.isEmpty ? null : _folderId),
          accent: AppColors.password,
          onTap: () async {
            final chosen = await widget.chooseFolder();
            if (chosen != null && mounted) setState(() => _folderId = chosen);
          },
        ),
        const SizedBox(height: 16),
        const FormLabel('Identifiant'),
        TextField(
          controller: _userCtrl,
          decoration: fieldDecoration('E-mail, pseudo, numéro...', accent: AppColors.password),
        ),
        const SizedBox(height: 16),
        const FormLabel('Mot de passe ou code'),
        TextField(
          controller: _passCtrl,
          obscureText: !_showPassword,
          onChanged: (_) => setState(() => _passwordError = null),
          decoration: fieldDecoration('Ce que tu veux garder', accent: AppColors.password).copyWith(
            errorText: _passwordError,
            suffixIcon: IconButton(
              tooltip: _showPassword ? 'Masquer' : 'Afficher',
              icon: Icon(_showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
              onPressed: () => setState(() => _showPassword = !_showPassword),
            ),
          ),
        ),
        const SizedBox(height: 10),
        PasswordStrengthBar(password: _passCtrl.text),
        const SizedBox(height: 16),
        const FormLabel('Commentaire'),
        TextField(
          controller: _commentCtrl,
          maxLines: 3,
          decoration: fieldDecoration('Une précision, une date...', accent: AppColors.password),
        ),
      ]),
    );
  }
}

/// Formulaire d'une note (création et modification).
Future<EntryDraft?> showNoteForm(
  BuildContext context, {
  VaultEntry? existing,
  required String initialFolderId,
  required String Function(String? folderId) folderPathOf,
  required Future<String?> Function() chooseFolder,
}) {
  return showDialog<EntryDraft>(
    context: context,
    builder: (_) => _NoteFormDialog(
      existing: existing,
      initialFolderId: initialFolderId,
      folderPathOf: folderPathOf,
      chooseFolder: chooseFolder,
    ),
  );
}

class _NoteFormDialog extends StatefulWidget {
  const _NoteFormDialog({
    this.existing,
    required this.initialFolderId,
    required this.folderPathOf,
    required this.chooseFolder,
  });

  final VaultEntry? existing;
  final String initialFolderId;
  final String Function(String? folderId) folderPathOf;
  final Future<String?> Function() chooseFolder;

  @override
  State<_NoteFormDialog> createState() => _NoteFormDialogState();
}

class _NoteFormDialogState extends State<_NoteFormDialog> {
  late String _folderId;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _contentCtrl;
  String? _noteError;

  @override
  void initState() {
    super.initState();
    _folderId = widget.initialFolderId;
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _contentCtrl = TextEditingController(text: widget.existing?.identifier ?? '');
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _titleCtrl.text.trim();
    final content = _contentCtrl.text.trim();
    if (title.isEmpty && content.isEmpty) {
      setState(() => _noteError = 'Écris au moins un titre ou du contenu.');
      return;
    }
    closeDialog(
      context,
      EntryDraft(
        title: title.isEmpty ? 'Note sans titre' : title,
        folderId: _folderId,
        identifier: _contentCtrl.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return VaultFormDialog(
      icon: Icons.notes_outlined,
      accent: AppColors.note,
      title: widget.existing == null ? 'Nouvelle note' : 'Modifier la note',
      subtitle: widget.existing == null ? 'Un texte libre, protégé dans le coffre' : null,
      submitLabel: 'Enregistrer',
      onSubmit: _submit,
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 8),
        const FormLabel('Titre'),
        TextField(
          controller: _titleCtrl,
          textCapitalization: TextCapitalization.sentences,
          decoration: fieldDecoration('Titre de la note', accent: AppColors.note),
        ),
        const SizedBox(height: 16),
        const FormLabel('Dossier'),
        _FolderField(
          path: widget.folderPathOf(_folderId.isEmpty ? null : _folderId),
          accent: AppColors.note,
          onTap: () async {
            final chosen = await widget.chooseFolder();
            if (chosen != null && mounted) setState(() => _folderId = chosen);
          },
        ),
        const SizedBox(height: 16),
        const FormLabel('Contenu'),
        TextField(
          controller: _contentCtrl,
          maxLines: 6,
          textCapitalization: TextCapitalization.sentences,
          decoration: fieldDecoration('Écris ce que tu veux garder...', accent: AppColors.note).copyWith(
            errorText: _noteError,
          ),
          onChanged: (_) {
            if (_noteError != null) setState(() => _noteError = null);
          },
        ),
      ]),
    );
  }
}

/// Choix d'un dossier de destination. Renvoie une chaîne vide pour la racine.
///
/// [title] s'adapte au contexte : « Déplacer vers... » pour une fiche déjà
/// rangée, « Choisir un dossier » à la création, où rien n'est encore déplacé.
Future<String?> pickFolder(
  BuildContext context, {
  required List<VaultFolder> folders,
  required String Function(String id) pathOf,
  Set<String> excludedIds = const {},
  String title = 'Déplacer vers...',
}) {
  final choices = folders.where((folder) => !excludedIds.contains(folder.id)).toList();
  return showDialog<String>(
    context: context,
    builder: (ctx) => SimpleDialog(
      backgroundColor: AppColors.shell,
      shape: dialogShape,
      title: Text(title),
      children: [
        SimpleDialogOption(
          onPressed: () => Navigator.pop(ctx, ''),
          child: const Row(children: [
            Icon(Icons.lock_outline, color: AppColors.signature, size: 20),
            SizedBox(width: 12),
            Text('Mon coffre'),
          ]),
        ),
        ...choices.map((folder) => SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, folder.id),
              child: Row(children: [
                const Icon(Icons.folder_outlined, color: AppColors.folder, size: 20),
                const SizedBox(width: 12),
                Expanded(child: Text(pathOf(folder.id), overflow: TextOverflow.ellipsis)),
              ]),
            )),
      ],
    ),
  );
}
