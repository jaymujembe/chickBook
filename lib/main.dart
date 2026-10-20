import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'features/analytics/providers/analytics_provider.dart';
import 'features/batches/providers/batch_provider.dart';
import 'features/more/providers/settings_provider.dart';
import 'features/vaccination/providers/vaccination_provider.dart';

void main() {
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