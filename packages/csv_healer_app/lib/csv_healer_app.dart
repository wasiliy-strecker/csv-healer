@Deprecated('Import package:csv_healer/csv_healer.dart instead.')
library;

import 'package:csv_healer/csv_healer.dart' as current;
import 'package:flutter/material.dart';

export 'package:csv_healer/csv_healer.dart' hide CsvHealerApp;

/// Temporary source-compatible shell for the unpublished local safety checkout.
class CsvHealerApp extends StatelessWidget {
  const CsvHealerApp({
    super.key,
    this.title = 'CSV Healer',
    this.editionLabel,
    this.workspaceBanner,
  });

  final String title;
  final String? editionLabel;
  final Widget? workspaceBanner;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: title,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF006D5B)),
      ),
      home: current.CsvHealerScreen(
        appName: title,
        editionLabel: editionLabel,
        workspaceBanner: workspaceBanner,
      ),
    );
  }
}
