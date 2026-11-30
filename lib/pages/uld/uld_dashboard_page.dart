import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../controllers/uld_controller.dart';
import '../../core/utils/auth_flow.dart';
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
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabSelected,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Ringkasan',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.report_problem_outlined),
            activeIcon: Icon(Icons.report_problem),
            label: 'Laporan',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.volunteer_activism_outlined),
            activeIcon: Icon(Icons.volunteer_activism),
            label: 'Pendamping',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_outlined),
            activeIcon: Icon(Icons.people),
            label: 'Mahasiswa',
          ),
        ],
      ),
    );
  }
}