import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'data/services/reminder_service.dart';
import 'features/analytics/providers/analytics_provider.dart';
import 'features/batches/providers/batch_provider.dart';
import 'features/more/providers/settings_provider.dart';
import 'features/vaccination/providers/vaccination_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set up the notifications. If it fails, the app still works without them.
  try {
    await ReminderService.instance.init();
  } catch (e) {
    debugPrint('Reminders could not start: $e');
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => BatchProvider()),
        ChangeNotifierProvider(create: (_) => VaccinationProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        // Analytics follows the batch list, so it refreshes by itself.
        ChangeNotifierProxyProvider<BatchProvider, AnalyticsProvider>(
          create: (_) => AnalyticsProvider(),
          update: (_, batches, analytics) =>
              analytics!..onBatchesChanged(batches.all),
        ),
      ],
      child: const FlockApp(),
    ),
  );
}