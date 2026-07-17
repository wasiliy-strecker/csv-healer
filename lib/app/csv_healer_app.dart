import 'package:flutter/material.dart';

import 'routing/app_router.dart';
import 'theme/app_theme.dart';

class CsvHealerApp extends StatefulWidget {
  const CsvHealerApp({super.key});

  @override
  State<CsvHealerApp> createState() => _CsvHealerAppState();
}

class _CsvHealerAppState extends State<CsvHealerApp> {
  late final _router = createAppRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'CSV Healer',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: _router,
    );
  }
}
