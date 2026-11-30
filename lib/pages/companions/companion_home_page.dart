import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/companion_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/auth_flow.dart';
import '../../core/widgets/accessible_button.dart';
import '../../core/widgets/difa_logo.dart';
import '../../core/widgets/error_banner.dart';
import '../../core/widgets/student_profile_sheet.dart';
import '../../core/widgets/user_avatar.dart';
import '../../models/companion_request.dart';
import '../navigation/campus_map_page.dart';

class CompanionHomePage extends StatefulWidget {
  const CompanionHomePage({super.key});

  @override
  State<CompanionHomePage> createState() => _CompanionHomePageState();
}

class _CompanionHomePageState extends State<CompanionHomePage> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadTasks();
    });
  }

  String _currentUid(BuildContext context) {
    final auth = context.read<AuthController>();
    return auth.sessionToken?.uid ?? auth.currentAccount?.uid ?? '';
  }

  void _loadTasks() {
    final uid = _currentUid(context);
    if (uid.isEmpty) return;
    context.read<CompanionController>().loadCompanionTasks(uid);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _CompanionDashboardTab(
        onRefresh: _loadTasks,
        onOpenProfile: () => setState(() => _tab = 2),
      ),
      const CampusMapPage(),
      const _CompanionAccountTab(),
    ];

    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.volunteer_activism_outlined),
            selectedIcon: Icon(Icons.volunteer_activism),
            label: 'Tugas',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map),
            label: 'Peta',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

class _CompanionAccountTab extends StatelessWidget {
  const _CompanionAccountTab();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final companionController = context.watch<CompanionController>();
    final account = auth.currentAccount;
    final fullName = account?.fullName.trim() ?? 'Relawan Pendamping';
    final hasPhone = account?.hasPhone ?? false;

    final tasks = companionController.requests;
    final activeCount = tasks.where((t) => t.isDicocokkan).length;
    final completedCount = tasks.where((t) => t.isSelesai).length;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          const Row(
            children: [
              DifaLogo(size: 30),
            ],
          ),
          const SizedBox(height: 20),
          Center(
            child: UserAvatar(
              fullName: fullName,
              avatarId: account?.avatarId ?? 'teal',
              photoBase64: account?.photoBase64,
              radius: 42,
              fallbackColor: const Color(0xFF0D9488),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            fullName,
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'Pendamping • ${account?.email ?? '-'}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          if ((account?.bio ?? '').isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '"${account!.bio!}"',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontStyle: FontStyle.italic,
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Center(
            child: Chip(
              avatar: Icon(
                auth.isGoogleAccount
                    ? Icons.verified_user_outlined
                    : Icons.mail_outline,
                size: 16,
                color: const Color(0xFF0D9488),
              ),
              label: Text(
                auth.isGoogleAccount
                    ? 'Masuk dengan Google'
                    : 'Masuk dengan email',
              ),
            ),
          ),
          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0D9488).withAlpha(20),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF0D9488).withAlpha(60)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        '$activeCount',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F766E),
                        ),
                      ),
                      const Text(
                        'Tugas Aktif',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: 32,
                  color: const Color(0xFF0D9488).withAlpha(60),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        '$completedCount',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F766E),
                        ),
                      ),
                      const Text(
                        'Pendampingan Selesai',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                _InfoRow(label: 'Nama', value: fullName),
                const Divider(height: 20),
                _InfoRow(label: 'Email', value: account?.email ?? '-'),
                const Divider(height: 20),
                _InfoRow(
                  label: 'No. Telepon',
                  value: hasPhone ? account!.phone! : 'Belum diisi',
                  warn: !hasPhone,
                ),
                const Divider(height: 20),
                _InfoRow(
                  label: 'Prodi / Fakultas',
                  value: (account?.major ?? '').isNotEmpty
                      ? account!.major!
                      : 'Belum diisi',
                ),
                const Divider(height: 20),
                _InfoRow(
                  label: 'Angkatan',
                  value: (account?.cohort ?? '').isNotEmpty
                      ? account!.cohort!
                      : 'Belum diisi',
                ),
                const Divider(height: 20),
                const _InfoRow(label: 'Peran', value: 'Relawan Pendamping'),
              ],
            ),
          ),
          const SizedBox(height: 16),

          Material(
            color: Colors.white,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.border),
            ),
            child: Column(
              children: [
                ListTile(
                  leading:
                      const Icon(Icons.edit_outlined, color: Color(0xFF0D9488)),
                  title: const Text(
                    'Edit Profil',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle:
                      const Text('Foto galeri/avatar, nama, kontak, prodi & bio'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () =>
                      Navigator.of(context).pushNamed('/complete-profile'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.history, color: AppColors.primary),
                  title: const Text(
                    'Semua Permintaan & Riwayat',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle:
                      const Text('Lihat permintaan masuk & riwayat tugas'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).pushNamed('/companions'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          AccessibleButton(
            label: 'Keluar',
            icon: Icons.logout,
            outlined: true,
            onPressed: () => confirmAndLogout(context),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool warn;

  const _InfoRow({
    required this.label,
    required this.value,
    this.warn = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary)),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: warn ? const Color(0xFFB45309) : null,
            ),
          ),
        ),
      ],
    );
  }
}

class _CompanionDashboardTab extends StatelessWidget {
  final VoidCallback onRefresh;
  final VoidCallback onOpenProfile;

  const _CompanionDashboardTab({
    required this.onRefresh,
    required this.onOpenProfile,
  });

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final companionController = context.watch<CompanionController>();
    final account = auth.currentAccount;
    final uid = auth.sessionToken?.uid ?? account?.uid ?? '';
    final fullName = account?.fullName.trim() ?? '';
    final firstName = fullName.isEmpty ? 'Relawan' : fullName.split(' ').first;

    final openRequests = companionController.openRequests;
    final tasks = companionController.requests;
    final activeTasks = tasks.where((t) => t.isDicocokkan).toList();
    final completedCount = tasks.where((t) => t.isSelesai).length;
    final isLoading = companionController.status == CompanionLoadStatus.loading;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async => onRefresh(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Row(
              children: [
                const DifaLogo(size: 30),
                const Spacer(),
                Semantics(
                  button: true,
                  label: 'Profil relawan pendamping',
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onOpenProfile,
                    child: UserAvatar(
                      fullName: fullName.isEmpty ? 'R' : fullName,
                      avatarId: account?.avatarId ?? 'teal',
                      photoBase64: account?.photoBase64,
                      radius: 18,
                      fallbackColor: const Color(0xFF0D9488),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Halo, $firstName 👋',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'Relawan Pendamping • Siap membantu mahasiswa hari ini',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0D9488), Color(0xFF0F766E)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.verified_user, color: Colors.white, size: 22),
                      SizedBox(width: 8),
                      Text(
                        'Dashboard Relawan Pendamping',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Terima permintaan pendampingan mahasiswa langsung di bawah ini atau pantau tugas aktifmu.',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _StatPill(
                        label: 'Permintaan Baru',
                        count: openRequests.length,
                      ),
                      const SizedBox(width: 10),
                      _StatPill(
                        label: 'Tugas Aktif',
                        count: activeTasks.length,
                      ),
                      const SizedBox(width: 10),
                      _StatPill(
                        label: 'Selesai',
                        count: completedCount,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _CompanionQuickAction(
                    icon: Icons.assignment_turned_in_outlined,
                    label: 'Semua Tugas',
                    color: const Color(0xFF0D9488),
                    onTap: () => Navigator.of(context).pushNamed('/companions'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _CompanionQuickAction(
                    icon: Icons.map_outlined,
                    label: 'Peta Kampus',
                    color: AppColors.primary,
                    onTap: () => Navigator.of(context).pushNamed('/map'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _CompanionQuickAction(
                    icon: Icons.report_problem_outlined,
                    label: 'Lapor Kendala',
                    color: const Color(0xFFE11D48),
                    onTap: () => Navigator.of(context).pushNamed('/reports'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Bagian 1: Permintaan Masuk (Bisa Langsung ACC)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Permintaan Masuk (${openRequests.length})',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                TextButton(
                  onPressed: onRefresh,
                  child: const Text('Segarkan'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (companionController.errorMessage != null) ...[
              ErrorBanner(message: companionController.errorMessage!),
              const SizedBox(height: 12),
            ],
            if (isLoading && openRequests.isEmpty && tasks.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (openRequests.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Text(
                  'Belum ada permintaan baru dari mahasiswa yang menunggu ACC.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
              )
            else
              ...openRequests.map(
                (req) => _OpenRequestCard(
                  request: req,
                  onAccept: () async {
                    final ok = await companionController.acceptRequest(
                      requestId: req.id,
                      companionUid: uid,
                    );
                    if (!context.mounted) return;
                    if (ok) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Permintaan pendampingan diterima!'),
                        ),
                      );
                    }
                  },
                ),
              ),

            const SizedBox(height: 24),

            // Bagian 2: Tugas Aktif yang Sudah Di-ACC
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Tugas Aktif Saya (${activeTasks.length})',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pushNamed('/companions'),
                  child: const Text('Riwayat'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (activeTasks.isEmpty)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.event_available,
                        size: 36, color: Color(0xFF0D9488)),
                    SizedBox(height: 8),
                    Text(
                      'Belum ada tugas pendampingan aktif saat ini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Ketuk "Terima (ACC)" pada permintaan masuk di atas untuk mengambil tugas.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              )
            else
              ...activeTasks.map(
                (req) => _ActiveTaskCard(
                  request: req,
                  onComplete: () => companionController.updateRequestStatus(
                    requestId: req.id,
                    newStatus: 'selesai',
                    currentUid: uid,
                    isCompanion: true,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final int count;

  const _StatPill({required this.label, required this.count});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(35),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$count',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompanionQuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _CompanionQuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withAlpha(28),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OpenRequestCard extends StatelessWidget {
  final CompanionRequest request;
  final VoidCallback onAccept;

  const _OpenRequestCard({
    required this.request,
    required this.onAccept,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFF0D9488)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    request.needs,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.orange.withAlpha(30),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Menunggu ACC',
                    style: TextStyle(
                      color: Colors.orange,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.schedule,
                    size: 15, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    request.schedule,
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => showStudentProfileSheet(
                context,
                studentUid: request.studentUid,
              ),
              icon: const Icon(Icons.person_search_outlined, size: 18),
              label: const Text('Lihat Profil Mahasiswa'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 40),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onAccept,
                icon: const Icon(Icons.check_circle, size: 18),
                label: const Text('Terima (ACC)'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0D9488),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 44),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActiveTaskCard extends StatelessWidget {
  final CompanionRequest request;
  final VoidCallback onComplete;

  const _ActiveTaskCard({
    required this.request,
    required this.onComplete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    request.needs,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue.withAlpha(30),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Aktif',
                    style: TextStyle(
                      color: Colors.blue,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.schedule,
                    size: 15, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    request.schedule,
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => showStudentProfileSheet(
                context,
                studentUid: request.studentUid,
              ),
              icon: const Icon(Icons.person_search_outlined, size: 18),
              label: const Text('Lihat Profil Mahasiswa'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 40),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onComplete,
                icon: const Icon(Icons.check_circle_outline, size: 18),
                label: const Text('Tandai Selesai'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 44),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}