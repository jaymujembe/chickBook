import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'features/more/widgets/reminder_sync.dart';
import 'shared/widgets/main_shell.dart';

class FlockApp extends StatelessWidget {
  const FlockApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'chickBook',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      // Keeps the phone's reminders up to date on every screen.
      builder: (context, child) =>
          ReminderSync(child: child ?? const SizedBox.shrink()),
      home: const MainShell(),
    );
  }
}