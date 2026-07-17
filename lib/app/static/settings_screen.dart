import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Einstellungen')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'Datenschutz ist keine Option, sondern Architektur.',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 20),
            const _SettingCard(
              icon: Icons.cloud_off_outlined,
              title: 'Keine Übertragung',
              description:
                  'CSV-Inhalte, Dateipfade, Vorschauen und Profile verlassen das Gerät nie.',
            ),
            const SizedBox(height: 12),
            const _SettingCard(
              icon: Icons.folder_copy_outlined,
              title: 'Lokale Profile',
              description:
                  'Eigene Reparaturprofile liegen versioniert im Application-Support-Ordner.',
            ),
            const SizedBox(height: 12),
            const _SettingCard(
              icon: Icons.shield_outlined,
              title: 'Sicherer Export',
              description:
                  'Originale werden nicht automatisch überschrieben. Batch-Exporte erhalten eindeutige Namen.',
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingCard extends StatelessWidget {
  const _SettingCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(18),
        leading: CircleAvatar(child: Icon(icon)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(description),
        ),
      ),
    );
  }
}
