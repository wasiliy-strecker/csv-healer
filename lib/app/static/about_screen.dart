import 'package:flutter/material.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Über CSV Healer')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Icon(
                  Icons.healing,
                  size: 64,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  'CSV Healer',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Repariert CSV-Dateien für Excel, DATEV, Shops und Banken.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Source-Available-Lizenz',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'PolyForm Noncommercial License 1.0.0. Nichtkommerzielle Nutzung ist erlaubt; kommerzielle Nutzung benötigt eine separate schriftliche Lizenz.',
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Technische Recruiting-Evaluation ist unter EVALUATION-GRANT.md zusätzlich erlaubt. Dieses Projekt ist source-available, nicht Open Source.',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Card(
                  child: ListTile(
                    contentPadding: EdgeInsets.all(18),
                    leading: Icon(Icons.person_outline),
                    title: Text('Entwickelt von Wasiliy Strecker'),
                    subtitle: Text(
                      'Flutter · Dart · Riverpod · lokale Datenverarbeitung',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
