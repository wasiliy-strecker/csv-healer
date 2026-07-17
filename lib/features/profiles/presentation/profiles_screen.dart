import 'package:csv_healer_core/csv_healer_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/profiles_controller.dart';
import '../domain/repair_profile.dart';

class ProfilesScreen extends ConsumerWidget {
  const ProfilesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profiles = ref.watch(profilesControllerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Reparaturprofile')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('createProfileButton'),
        onPressed: () => _editProfile(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Profil erstellen'),
      ),
      body: SafeArea(
        child: profiles.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => _ProfileError(
            onRetry: () => ref.invalidate(profilesControllerProvider),
          ),
          data: (items) => ListView(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 96),
            children: [
              Text(
                'Profile speichern wiederkehrende Exportregeln lokal auf diesem Gerät.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 20),
              for (final profile in items) ...[
                _ProfileCard(
                  profile: profile,
                  onEdit: profile.isBuiltIn
                      ? null
                      : () => _editProfile(context, ref, profile: profile),
                  onDelete: profile.isBuiltIn
                      ? null
                      : () => _deleteProfile(context, ref, profile),
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editProfile(
    BuildContext context,
    WidgetRef ref, {
    RepairProfile? profile,
  }) async {
    final result = await showDialog<RepairProfile>(
      context: context,
      builder: (context) => _ProfileEditor(profile: profile),
    );
    if (result == null) return;
    await ref.read(profilesControllerProvider.notifier).saveProfile(result);
  }

  Future<void> _deleteProfile(
    BuildContext context,
    WidgetRef ref,
    RepairProfile profile,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Profil löschen?'),
        content: Text('„${profile.name}“ wird nur auf diesem Gerät gelöscht.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Löschen'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref
          .read(profilesControllerProvider.notifier)
          .deleteProfile(profile.id);
    }
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.profile,
    required this.onEdit,
    required this.onDelete,
  });

  final RepairProfile profile;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              child: Icon(
                profile.isBuiltIn ? Icons.verified_outlined : Icons.tune,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          profile.name,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      if (profile.isBuiltIn) ...[
                        const SizedBox(width: 8),
                        const Chip(
                          label: Text('Integriert'),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(label: Text(profile.headerPolicy.label)),
                      Chip(label: Text(profile.delimiter.label)),
                      Chip(
                        label: Text(
                          profile.includeBom ? 'Mit BOM' : 'Ohne BOM',
                        ),
                      ),
                      Chip(
                        label: Text(
                          'Dezimal-${profile.decimalSeparator.label}',
                        ),
                      ),
                      Chip(label: Text('Suffix: ${profile.fileSuffix}')),
                    ],
                  ),
                ],
              ),
            ),
            if (onEdit != null)
              IconButton(
                tooltip: 'Bearbeiten',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
              ),
            if (onDelete != null)
              IconButton(
                tooltip: 'Löschen',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProfileEditor extends StatefulWidget {
  const _ProfileEditor({this.profile});

  final RepairProfile? profile;

  @override
  State<_ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends State<_ProfileEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _suffixController;
  late HeaderPolicy _headerPolicy;
  late CsvDelimiter _delimiter;
  late DecimalSeparator _decimalSeparator;
  late bool _includeBom;
  late bool _autoConvert;

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    _nameController = TextEditingController(text: profile?.name ?? '');
    _suffixController = TextEditingController(
      text: profile?.fileSuffix ?? '_repariert',
    );
    _headerPolicy = profile?.headerPolicy ?? HeaderPolicy.automatic;
    _delimiter = profile?.delimiter ?? CsvDelimiter.semicolon;
    _decimalSeparator = profile?.decimalSeparator ?? DecimalSeparator.comma;
    _includeBom = profile?.includeBom ?? true;
    _autoConvert = profile?.autoConvertNumericColumns ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _suffixController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.profile == null ? 'Profil erstellen' : 'Profil bearbeiten',
      ),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  key: const Key('profileNameField'),
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Profilname'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Bitte einen Namen eingeben.'
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<HeaderPolicy>(
                  initialValue: _headerPolicy,
                  decoration: const InputDecoration(labelText: 'Kopfzeile'),
                  items: HeaderPolicy.values
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(value.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _headerPolicy = value!),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<CsvDelimiter>(
                  initialValue: _delimiter,
                  decoration: const InputDecoration(labelText: 'Trennzeichen'),
                  items: CsvDelimiter.values
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(value.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _delimiter = value!),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<DecimalSeparator>(
                  initialValue: _decimalSeparator,
                  decoration: const InputDecoration(
                    labelText: 'Ziel-Dezimaltrennzeichen',
                  ),
                  items: DecimalSeparator.values
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(value.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setState(() => _decimalSeparator = value!),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('profileSuffixField'),
                  controller: _suffixController,
                  decoration: const InputDecoration(
                    labelText: 'Dateisuffix',
                    helperText: 'Beispiel: _repariert',
                  ),
                  validator: (value) =>
                      value == null || !RepairProfile.isValidFileSuffix(value)
                      ? '1–40 Zeichen, ohne \\/:*?"<>| verwenden.'
                      : null,
                ),
                SwitchListTile(
                  value: _includeBom,
                  onChanged: (value) => setState(() => _includeBom = value),
                  title: const Text('UTF-8 BOM schreiben'),
                ),
                SwitchListTile(
                  value: _autoConvert,
                  onChanged: (value) => setState(() => _autoConvert = value),
                  title: const Text(
                    'Sichere Zahlenspalten automatisch umwandeln',
                  ),
                  subtitle: const Text(
                    'Kennungen, PLZ, Artikelnummern, IBANs und Datumswerte bleiben geschützt.',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Abbrechen'),
        ),
        FilledButton(
          key: const Key('saveProfileButton'),
          onPressed: _save,
          child: const Text('Speichern'),
        ),
      ],
    );
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final now = DateTime.now().microsecondsSinceEpoch;
    Navigator.pop(
      context,
      RepairProfile(
        id: widget.profile?.id ?? 'custom-$now',
        name: _nameController.text.trim(),
        headerPolicy: _headerPolicy,
        delimiter: _delimiter,
        includeBom: _includeBom,
        decimalSeparator: _decimalSeparator,
        autoConvertNumericColumns: _autoConvert,
        fileSuffix: _suffixController.text,
      ),
    );
  }
}

class _ProfileError extends StatelessWidget {
  const _ProfileError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 44),
          const SizedBox(height: 12),
          const Text('Profile konnten nicht lokal geladen werden.'),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onRetry, child: const Text('Erneut laden')),
        ],
      ),
    );
  }
}
