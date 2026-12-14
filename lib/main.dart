import 'package:flutter/material.dart';
import 'screens/cashbook_screen.dart';
import 'screens/inventory_screen.dart';
import 'screens/report_screen.dart';
import 'screens/settings_screen.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const QuanLyKhoApp());
}

class QuanLyKhoApp extends StatelessWidget {
  const QuanLyKhoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Quản Lý Kho Hàng',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightSeniorTheme,
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const InventoryScreen(),
      const ReportScreen(),
      const CashBookScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      body: pages[_tabIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        height: 74,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined, size: 28),
            selectedIcon: Icon(Icons.inventory_2, size: 28),
            label: 'Kho Hàng',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined, size: 28),
            selectedIcon: Icon(Icons.bar_chart, size: 28),
            label: 'Báo Cáo',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined, size: 28),
            selectedIcon: Icon(Icons.account_balance_wallet, size: 28),
            label: 'Thu Chi',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined, size: 28),
            selectedIcon: Icon(Icons.settings, size: 28),
            label: 'Cài Đặt',
          ),
        ],
      ),
    );
  }
}
