import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../features/analytics/screens/analytics_screen.dart';
import '../../features/batches/screens/batches_screen.dart';
import '../../features/dashboard/screens/dashboard_screen.dart';
import '../../features/more/screens/more_screen.dart';
import 'app_bottom_nav.dart';
import 'quick_action_tile.dart';
import '../../features/batches/screens/record_mortality_screen.dart';
import '../../features/batches/screens/log_feed_screen.dart';
import '../../features/batches/screens/add_expense_screen.dart';
import '../../features/vaccination/screens/vaccination_screen.dart';
import '../../features/batches/screens/add_sale_screen.dart';
import '../../features/batches/screens/add_weight_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  static const List<Widget> _pages = [
    DashboardScreen(),
    BatchesScreen(),
    AnalyticsScreen(),
    MoreScreen(),
  ];

    void _openMortality() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const RecordMortalityScreen()),
    );
  }

    void _openLogFeed() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const LogFeedScreen()),
    );
  }

    void _openAddExpense() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AddExpenseScreen()),
    );
  }

    void _openVaccination() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const VaccinationScreen()),
    );
  }

    void _openAddSale() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AddSaleScreen()),
    );
  }

    void _openAddWeight() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AddWeightScreen()),
    );
  }

  void _openQuickLog() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        // For now every option just closes the sheet.
        // Later each one opens its own form.
        void close() => Navigator.pop(sheetContext);

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Quick log',
                  style: Theme.of(sheetContext).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                QuickActionTile(
                  icon: Icons.heart_broken_outlined,
                  label: 'Record mortality',
                  color: AppColors.mortality,
                  tint: AppColors.mortalityTint,
                                   onTap: () {
                    close();
                    _openMortality();
                  },
                ),
                QuickActionTile(
                  icon: Icons.grain,
                  label: 'Log feed',
                  color: AppColors.feed,
                  tint: AppColors.feedTint,
                                    onTap: () {
                    close();
                    _openLogFeed();
                  },
                ),
                  QuickActionTile(
                  icon: Icons.scale_outlined,
                  label: 'Record weight',
                  color: AppColors.slateText,
                  tint: AppColors.chipBackground,
                  onTap: () {
                    close();
                    _openAddWeight();
                  },
                ),
                QuickActionTile(
                  icon: Icons.vaccines_outlined,
                  label: 'Record vaccination',
                  color: AppColors.vaccine,
                  tint: AppColors.vaccineTint,
                  onTap: () {
                    close();
                    _openVaccination();
                  },
                ),
                QuickActionTile(
                  icon: Icons.payments_outlined,
                  label: 'Add expense',
                  color: AppColors.money,
                  tint: AppColors.moneyTint,
                                    onTap: () {
                    close();
                    _openAddExpense();
                  },
                ),
                QuickActionTile(
                  icon: Icons.sell_outlined,
                  label: 'Record sale',
                  color: AppColors.primary,
                  tint: AppColors.greenTint,
                  onTap: () {
                    close();
                    _openAddSale();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: AppTheme.fabShadow,
        ),
        child: FloatingActionButton(
          onPressed: _openQuickLog,
          backgroundColor: AppColors.primaryDark,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: const CircleBorder(
            side: BorderSide(color: Colors.white, width: 4),
          ),
          child: const Icon(Icons.add_rounded, size: 32),
        ),
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
      ),
    );
  }
}