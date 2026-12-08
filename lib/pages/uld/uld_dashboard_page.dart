import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../controllers/uld_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/auth_flow.dart';
import '../../core/widgets/liquid_glass_nav_bar.dart';
import 'uld_companions_tab.dart';
import 'uld_overview_tab.dart';
import 'uld_reports_tab.dart';
import 'uld_users_tab.dart';

class UldDashboardPage extends StatefulWidget {
  const UldDashboardPage({super.key});

  @override
  State<UldDashboardPage> createState() => _UldDashboardPageState();
}

class _UldDashboardPageState extends State<UldDashboardPage> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctrl = context.read<UldController>();
      ctrl.loadOverview();
      ctrl.loadReports();
      ctrl.loadCompanions();
      ctrl.loadStudents();
    });
  }

  void _onTabSelected(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      UldOverviewTab(onNavigateTab: _onTabSelected),
      const UldReportsTab(),
      const UldCompanionsTab(),
      const UldUsersTab(),
    ];

    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: const Text('Dashboard ULD'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Keluar',
            onPressed: () => confirmAndLogout(context),
          ),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: tabs,
      ),
      bottomNavigationBar: LiquidGlassNavBar(
        currentIndex: _currentIndex,
        onTap: _onTabSelected,
        accentColor: AppColors.primary,
        items: const [
          LiquidNavItem(
            icon: Icons.dashboard_outlined,
            selectedIcon: Icons.dashboard_rounded,
            label: 'Ringkasan',
          ),
          LiquidNavItem(
            icon: Icons.report_problem_outlined,
            selectedIcon: Icons.report_problem_rounded,
            label: 'Laporan',
          ),
          LiquidNavItem(
            icon: Icons.volunteer_activism_outlined,
            selectedIcon: Icons.volunteer_activism,
            label: 'Pendamping',
          ),
          LiquidNavItem(
            icon: Icons.people_outline,
            selectedIcon: Icons.people_rounded,
            label: 'Mahasiswa',
          ),
        ],
      ),
    );
  }
}