import 'package:flutter/material.dart';

import 'dashboard_screen.dart';
import 'medications/medication_list_screen.dart';
import 'more/more_screen.dart';
import 'photos/photo_journal_screen.dart';
import 'symptoms/symptom_tracker_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;
  final GlobalKey<DashboardScreenState> _dashboardKey =
      GlobalKey<DashboardScreenState>();

  void _navigateToTab(int index) {
    setState(() => _currentIndex = index);
    if (index == 0) {
      _dashboardKey.currentState?.reload();
    }
  }

  void _refreshDashboard() {
    _dashboardKey.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          DashboardScreen(
            key: _dashboardKey,
            onNavigateTab: _navigateToTab,
          ),
          SymptomTrackerScreen(onDataChanged: _refreshDashboard),
          PhotoJournalScreen(onDataChanged: _refreshDashboard),
          MedicationListScreen(onDataChanged: _refreshDashboard),
          MoreScreen(onDataChanged: _refreshDashboard),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _navigateToTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'হোম',
          ),
          NavigationDestination(
            icon: Icon(Icons.monitor_heart_outlined),
            selectedIcon: Icon(Icons.monitor_heart_rounded),
            label: 'লক্ষণ',
          ),
          NavigationDestination(
            icon: Icon(Icons.photo_camera_outlined),
            selectedIcon: Icon(Icons.photo_camera_rounded),
            label: 'ছবি',
          ),
          NavigationDestination(
            icon: Icon(Icons.medication_outlined),
            selectedIcon: Icon(Icons.medication_rounded),
            label: 'ওষুধ',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'আরও',
          ),
        ],
      ),
    );
  }
}
