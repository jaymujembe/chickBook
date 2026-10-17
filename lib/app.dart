import 'package:flutter/material.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';

class FlockApp extends StatelessWidget {
  const FlockApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'chickBook',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const Scaffold(
        body: Center(child: Text('chickBook is alive')),
      ),
    );
  }
}