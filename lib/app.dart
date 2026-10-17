import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'shared/widgets/main_shell.dart';

class FlockApp extends StatelessWidget {
  const FlockApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'chickBook',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const MainShell(),
    );
  }
}