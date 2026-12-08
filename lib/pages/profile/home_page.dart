import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../controllers/accessibility_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/companion_controller.dart';
import '../../controllers/map_controller.dart';
import '../../controllers/notification_controller.dart';
import '../../controllers/report_controller.dart';
import '../../core/services/tts_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/auth_flow.dart';
import '../../core/widgets/accessible_button.dart';
import '../../core/widgets/difa_logo.dart';
import '../../core/widgets/liquid_glass_nav_bar.dart';
import '../../core/widgets/scene_illustration.dart';
import '../../core/widgets/user_avatar.dart';
import '../../models/app_notification.dart';
import '../../models/campus_map.dart';
import '../../models/disability_profile.dart';
import '../../models/user_account.dart';
import '../ai/ai_conversion_page.dart';
import '../navigation/campus_map_page.dart';

/// Boundary: HomePage
/// Merealisasikan "viewAdaptedHomeScreen()" pada UC-04, sekaligus
/// pintu masuk ke fitur yang sudah selesai dibangun.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;
  bool _bannerDismissed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final map = context.read<MapController>();
      if (map.status == MapLoadStatus.idle) map.showCampusMap();

      final auth = context.read<AuthController>();
      final accessibility = context.read<AccessibilityController>();
      final companion = context.read<CompanionController>();
      final report = context.read<ReportController>();
      final uid = auth.sessionToken?.uid ?? auth.currentAccount?.uid;

      if (uid != null && uid.isNotEmpty) {
        if (accessibility.status != AccessibilityLoadStatus.loading &&
            (accessibility.status == AccessibilityLoadStatus.idle ||
                accessibility.profile == null)) {
          accessibility.loadAccessibilityProfile(uid);
        }
        if (companion.status == CompanionLoadStatus.idle) {
          companion.loadStudentRequests(uid);
        }
        if (report.status == ReportLoadStatus.idle) {
          report.loadMyReports(uid);
        }
      }
    });
  }

  void _showNotificationsSheet() {
    final auth = context.read<AuthController>();
    final uid = auth.sessionToken?.uid ?? auth.currentAccount?.uid;
    if (uid != null && uid.isNotEmpty) {
      context.read<CompanionController>().loadStudentRequests(uid);
      context.read<ReportController>().loadMyReports(uid);
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _NotificationSheet(
        onTapNotification: (notif) {
          context.read<NotificationController>().markAsRead(notif.id);
          Navigator.of(sheetContext).pop();
          Navigator.of(context).pushNamed(notif.routeName);
        },
      ),
    );
  }

  /// Membuka peta langsung ke lantai dan ruangan tujuan yang dipilih
  void _navigateToLocation(CampusLocation location, {String? startId}) {
    Navigator.of(context).pushNamed(
      '/campus-map',
      arguments: <String, dynamic>{
        'targetRoomId': location.id,
        'selectedFloor': location.floor,
        if (startId != null) 'startLocationId': startId,
        'autoCalculateRoute': true,
      },
    );
  }

  /// Menampilkan detail lengkap fasilitas terlebih dahulu (bukan langsung ke peta)
  void _showFacilityDetailSheet(CampusLocation location) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _FacilityDetailSheet(
        location: location,
        onNavigateToMap: () {
          Navigator.of(sheetContext).pop();
          _navigateToLocation(location);
        },
        onReportIssue: () {
          Navigator.of(sheetContext).pop();
          Navigator.of(context).pushNamed('/reports');
        },
      ),
    );
  }

  /// Global Search: mencari fitur aplikasi, layanan kampus, sekaligus ruangan
  void _showGlobalSearchSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _GlobalSearchSheet(
        onSelectLocation: (loc) {
          Navigator.of(sheetContext).pop();
          _showFacilityDetailSheet(loc);
        },
        onSelectAction: (actionId) {
          Navigator.of(sheetContext).pop();
          switch (actionId) {
            case 'route':
              _showQuickNavigationSheet();
              break;
            case 'sos':
              _showEmergencyDialog();
              break;
            case 'ai':
              setState(() => _tab = 2);
              break;
            case 'companions':
              Navigator.of(context).pushNamed('/companions');
              break;
            case 'reports':
              Navigator.of(context).pushNamed('/reports');
              break;
            case 'profile_disability':
              Navigator.of(context).pushNamed('/profile');
              break;
          }
        },
      ),
    );
  }

  void _showQuickNavigationSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _QuickNavigationSheet(
        onStartRoute: (startId, destLoc) {
          Navigator.of(sheetContext).pop();
          _navigateToLocation(destLoc, startId: startId);
        },
      ),
    );
  }

  void _showAllFacilitiesSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _AllFacilitiesSheet(
        onSelectLocation: (loc) {
          Navigator.of(sheetContext).pop();
          _showFacilityDetailSheet(loc);
        },
      ),
    );
  }

  void _showEmergencyDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.emergency, color: Color(0xFFDC2626), size: 28),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'SOS / Bantuan Darurat',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
              ),
            ),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Butuh bantuan segera di area kampus? Pilih layanan darurat di bawah ini:',
              style: TextStyle(fontSize: 14),
            ),
            SizedBox(height: 14),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: Color(0xFFFEE2E2),
                child: Icon(Icons.support_agent, color: Color(0xFFDC2626)),
              ),
              title: Text(
                'Posko ULD & Pendamping Kampus',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              subtitle: Text('Lantai 1 • Dekat Ruang Emergency & Ramp Utama'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: Color(0xFFFEF3C7),
                child: Icon(Icons.health_and_safety, color: Color(0xFFD97706)),
              ),
              title: Text(
                'Titik Kumpul Darurat (Assembly Point)',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              subtitle: Text('Area Terbuka Depan Pintu Samping (Akses Ramp)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Tutup'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.volunteer_activism, size: 18),
            label: const Text('Panggil Pendamping'),
            onPressed: () {
              Navigator.of(dialogContext).pop();
              Navigator.of(context).pushNamed('/companions');
            },
          ),
        ],
      ),
    );
  }

  void _onDestination(int index) {
    setState(() => _tab = index);
  }

  Future<void> _logout() => confirmAndLogout(context);

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final accessibility = context.watch<AccessibilityController>();
    final companion = context.watch<CompanionController>();
    final report = context.watch<ReportController>();
    final notifCtrl = context.watch<NotificationController>();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<NotificationController>().syncFromAppState(
            account: auth.currentAccount,
            hasPassword: auth.hasPassword,
            disabilityProfile: accessibility.profile,
            companionRequests: companion.requests,
            reports: report.myReports,
          );
    });

    final name = auth.currentAccount?.fullName ?? 'Pengguna';
    final avatarId = auth.currentAccount?.avatarId;
    final photoBase64 = auth.currentAccount?.photoBase64;
    final unreadCount = notifCtrl.unreadCount;

    return Scaffold(
      extendBody: true,
      appBar: _tab == 1
          ? null
          : AppBar(
              title: const DifaLogo(size: 30),
              actions: [
                IconButton(
                  tooltip: unreadCount > 0
                      ? 'Notifikasi ($unreadCount belum dibaca)'
                      : 'Notifikasi',
                  onPressed: _showNotificationsSheet,
                  icon: Badge(
                    isLabelVisible: unreadCount > 0,
                    label: Text(unreadCount > 9 ? '9+' : '$unreadCount'),
                    child: const Icon(Icons.notifications_none),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Semantics(
                    button: true,
                    label: 'Profil saya',
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => setState(() => _tab = 3),
                      child: UserAvatar(
                        fullName: name,
                        avatarId: avatarId,
                        photoBase64: photoBase64,
                        radius: 16,
                        fallbackColor: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
      body: _tab == 1
          ? const CampusMapPage()
          : SafeArea(
              bottom: false,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: _buildTab(auth, accessibility, name),
                ),
              ),
            ),
      bottomNavigationBar: LiquidGlassNavBar(
        currentIndex: _tab,
        onTap: _onDestination,
        accentColor: AppColors.primary,
        items: const [
          LiquidNavItem(
            icon: Icons.home_outlined,
            selectedIcon: Icons.home_rounded,
            label: 'Beranda',
          ),
          LiquidNavItem(
            icon: Icons.map_outlined,
            selectedIcon: Icons.map_rounded,
            label: 'Peta',
          ),
          LiquidNavItem(
            icon: Icons.auto_awesome_outlined,
            selectedIcon: Icons.auto_awesome,
            label: 'AI Konversi',
          ),
          LiquidNavItem(
            icon: Icons.person_outline,
            selectedIcon: Icons.person_rounded,
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  Widget _buildTab(
    AuthController auth,
    AccessibilityController accessibility,
    String name,
  ) {
    switch (_tab) {
      case 1:
        return const CampusMapPage();
      case 2:
        return _buildAiTab();
      case 3:
        return _buildProfileTab(auth, accessibility, name);
      default:
        return _buildHomeTab(accessibility, name);
    }
  }

  // ---------------------------------------------------------------- Beranda

  Widget _buildHomeTab(AccessibilityController accessibility, String name) {
    final textTheme = Theme.of(context).textTheme;
    final firstName = name.trim().split(' ').first;
    final map = context.watch<MapController>();
    final auth = context.watch<AuthController>();
    final missing = _missingItems(auth, accessibility);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 108),
      children: [
        Text(
          'Halo, $firstName 👋',
          style:
              textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 2),
        Text(
          'Semangat hari ini!',
          style:
              textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        if (missing.isNotEmpty && !_bannerDismissed) ...[
          _CompleteProfileBanner(
            missing: missing,
            onComplete: () =>
                Navigator.of(context).pushNamed('/complete-profile'),
            onDismiss: () => setState(() => _bannerDismissed = true),
          ),
          const SizedBox(height: 16),
        ],
        _SearchBar(onTap: _showGlobalSearchSheet),
        const SizedBox(height: 20),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _QuickAction(
                icon: Icons.emergency_outlined,
                label: 'SOS / Darurat',
                color: const Color(0xFFDC2626),
                onTap: _showEmergencyDialog,
              ),
              _QuickAction(
                icon: Icons.alt_route,
                label: 'Rute',
                color: const Color(0xFF0D9488),
                onTap: _showQuickNavigationSheet,
              ),
              _QuickAction(
                icon: Icons.auto_awesome,
                label: 'Materi AI',
                color: const Color(0xFF7C3AED),
                onTap: () => setState(() => _tab = 2),
              ),
              _QuickAction(
                icon: Icons.volunteer_activism,
                label: 'Pendamping',
                color: const Color(0xFFEA580C),
                onTap: () => Navigator.of(context).pushNamed('/companions'),
              ),
              _QuickAction(
                icon: Icons.feedback_outlined,
                label: 'Lapor',
                color: const Color(0xFFDB2777),
                onTap: () => Navigator.of(context).pushNamed('/reports'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const _IllustratedBanner(),
        const SizedBox(height: 12),
        _ModeInfo(
          text: _modeDescription(
            accessibility.profile,
            auth.currentAccount?.role,
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Info & Status Fasilitas',
                    style: textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const Text(
                    'Ketuk kartu untuk cek kelengkapan aksesibilitas',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: _showAllFacilitiesSheet,
              child: const Text('Direktori'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _buildFacilities(map),
      ],
    );
  }

  Widget _buildFacilities(MapController map) {
    if (map.status == MapLoadStatus.idle ||
        map.status == MapLoadStatus.loading) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (map.status == MapLoadStatus.error) {
      return const Text('Data fasilitas belum bisa dimuat.');
    }
    final items = (map.campusMap?.locations ?? const <CampusLocation>[])
        .where((l) => l.isWheelchairAccessible)
        .take(6)
        .toList();

    return SizedBox(
      height: 214,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) => _FacilityCard(
          location: items[i],
          onTap: () => _showFacilityDetailSheet(items[i]),
        ),
      ),
    );
  }

  List<String> _missingItems(
    AuthController auth,
    AccessibilityController accessibility,
  ) {
    final account = auth.currentAccount;
    if (account == null) return const [];
    final missing = <String>[];
    if (!account.hasPhone) missing.add('No. telepon');
    if (account.role == UserRole.mahasiswa &&
        (accessibility.profile?.isEmpty ?? true)) {
      missing.add('Jenis disabilitas');
    }
    if (!auth.hasPassword) missing.add('Password');
    return missing;
  }

  String _modeDescription(DisabilityProfile? profile, [UserRole? role]) {
    if (role == UserRole.pendamping) {
      return 'Tampilan standar untuk akun pendamping.';
    }
    if (profile == null || profile.isEmpty) {
      return 'Tampilan standar — belum ada kategori disabilitas yang diatur.';
    }
    if (profile.isNetra) {
      return 'Mode tampilan: kontras tinggi & teks besar, dioptimalkan untuk screen reader.';
    }
    if (profile.isFisik) {
      return 'Mode tampilan: target sentuh diperbesar untuk kemudahan navigasi.';
    }
    return 'Mode tampilan: standar, notifikasi disesuaikan untuk kebutuhan dengar/bicara.';
  }

  // ------------------------------------------------------------ AI Konversi

  Widget _buildAiTab() => const AiConversionPage();

  // ----------------------------------------------------------------- Profil

  Widget _buildProfileTab(
    AuthController auth,
    AccessibilityController accessibility,
    String name,
  ) {
    final account = auth.currentAccount;
    final textTheme = Theme.of(context).textTheme;
    final categories =
        accessibility.profile?.categories ?? const <DisabilityCategory>[];
    final isMahasiswa = account == null || account.role == UserRole.mahasiswa;
    final missing = _missingItems(auth, accessibility);
    final categoryText = categories.isEmpty
        ? 'Belum diisi'
        : categories.map((c) => c.label).join(', ');

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 108),
      children: [
        Center(
          child: UserAvatar(
            fullName: name,
            avatarId: account?.avatarId,
            photoBase64: account?.photoBase64,
            radius: 40,
            fallbackColor: AppColors.primary,
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            name,
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        if (account != null) ...[
          Center(
            child: Text(
              '${account.role.label} • ${account.email}',
              style: textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textSecondary),
            ),
          ),
          if ((account.bio ?? '').isNotEmpty) ...[
            const SizedBox(height: 6),
            Center(
              child: Text(
                '"${account.bio!}"',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontStyle: FontStyle.italic,
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Center(
            child: Chip(
              avatar: Icon(
                auth.isGoogleAccount
                    ? Icons.verified_user_outlined
                    : Icons.mail_outline,
                size: 16,
              ),
              label: Text(
                auth.isGoogleAccount
                    ? 'Masuk dengan Google'
                    : 'Masuk dengan email',
              ),
            ),
          ),
          const SizedBox(height: 16),
          _InfoCard(
            rows: [
              _InfoRow('Nama', account.fullName),
              _InfoRow('Email', account.email),
              _InfoRow(
                'No. telepon',
                account.hasPhone ? account.phone! : 'Belum diisi',
                warn: !account.hasPhone,
              ),
              _InfoRow(
                'Prodi / Fakultas',
                (account.major ?? '').isNotEmpty ? account.major! : 'Belum diisi',
              ),
              _InfoRow(
                'Angkatan',
                (account.cohort ?? '').isNotEmpty ? account.cohort! : 'Belum diisi',
              ),
              _InfoRow('Peran', account.role.label),
              if (isMahasiswa)
                _InfoRow('Jenis disabilitas', categoryText,
                    warn: categories.isEmpty),
              _InfoRow(
                'Password',
                auth.hasPassword ? 'Sudah dibuat' : 'Belum dibuat',
                warn: !auth.hasPassword,
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        _MenuCard(
          children: [
            _MenuTile(
              icon: Icons.edit_outlined,
              title: missing.isNotEmpty ? 'Lengkapi Profil' : 'Edit Profil',
              subtitle: auth.hasPassword
                  ? 'Foto avatar, nama, no. telepon, prodi & bio'
                  : 'Foto avatar, nama, no. telepon, prodi, bio & password',
              onTap: () => Navigator.of(context).pushNamed('/complete-profile'),
            ),
            if (isMahasiswa)
              _MenuTile(
                icon: Icons.accessible_forward,
                title: 'Profil Disabilitas',
                subtitle: categoryText,
                onTap: () => Navigator.of(context).pushNamed('/profile'),
              ),
            if (account != null && !auth.hasPassword)
              _MenuTile(
                icon: Icons.lock_outline,
                title: 'Atur Password',
                subtitle: 'Agar bisa login dengan email',
                onTap: () =>
                    Navigator.of(context).pushNamed('/complete-profile'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        _ModeInfo(text: _modeDescription(accessibility.profile, account?.role)),
        const SizedBox(height: 20),
        AccessibleButton(
          label: 'Keluar',
          icon: Icons.logout,
          outlined: true,
          onPressed: _logout,
        ),
      ],
    );
  }
}

// ------------------------------------------------------------ Bottom Sheets

class _NotificationSheet extends StatelessWidget {
  final ValueChanged<AppNotification> onTapNotification;

  const _NotificationSheet({required this.onTapNotification});

  String _formatRelativeTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    return '${diff.inDays} hari lalu';
  }

  @override
  Widget build(BuildContext context) {
    final notifCtrl = context.watch<NotificationController>();
    final items = notifCtrl.notifications;
    final unread = notifCtrl.unreadCount;

    return Container(
      height: MediaQuery.of(context).size.height * 0.74,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Notifikasi & Pembaruan',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Status pendampingan, laporan ULD & profil aksesibilitas',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (unread > 0)
                TextButton(
                  onPressed: notifCtrl.markAllAsRead,
                  child: const Text(
                    'Tandai dibaca',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: items.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.notifications_off_outlined,
                          size: 44,
                          color: AppColors.textSecondary,
                        ),
                        SizedBox(height: 10),
                        Text(
                          'Belum ada notifikasi baru',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Pembaruan pendamping dan laporan fasilitas akan muncul di sini.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => onTapNotification(item),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: item.isUnread
                                ? AppColors.surfaceTint
                                : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: item.isUnread
                                  ? AppColors.primary.withAlpha(90)
                                  : AppColors.border,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: item.color.withAlpha(30),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(item.icon, color: item.color),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            item.categoryLabel,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: item.color,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          _formatRelativeTime(item.timestamp),
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      item.title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      item.body,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.textSecondary,
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (item.isUnread) ...[
                                const SizedBox(width: 8),
                                Container(
                                  width: 9,
                                  height: 9,
                                  margin: const EdgeInsets.only(top: 4),
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _AppActionItem {
  final String id;
  final String title;
  final String subtitle;
  final String keywords;
  final IconData icon;
  final Color color;

  const _AppActionItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.keywords,
    required this.icon,
    required this.color,
  });
}

const List<_AppActionItem> _globalAppActions = [
  _AppActionItem(
    id: 'companions',
    title: 'Layanan Pendamping Kampus',
    subtitle: 'Ajukan bantuan pendampingan mobilitas & akademik',
    keywords: 'pendamping teman bantu relawan uld kursi roda mobilitas',
    icon: Icons.volunteer_activism,
    color: Color(0xFFEA580C),
  ),
  _AppActionItem(
    id: 'ai',
    title: 'AI Konversi Materi Kuliah',
    subtitle: 'Ubah dokumen kuliah ke audio atau teks aksesibel',
    keywords: 'ai konversi materi audio teks baca suara netra',
    icon: Icons.auto_awesome,
    color: Color(0xFF7C3AED),
  ),
  _AppActionItem(
    id: 'reports',
    title: 'Lapor Kendala Aksesibilitas',
    subtitle: 'Laporkan ramp rusak, lift mati, atau jalur terhalang',
    keywords: 'lapor keluhan rusak kendala ramp lift terhalang',
    icon: Icons.feedback_outlined,
    color: Color(0xFFDB2777),
  ),
  _AppActionItem(
    id: 'sos',
    title: 'SOS / Titik Kumpul Darurat',
    subtitle: 'Bantuan cepat posko ULD & assembly point kampus',
    keywords: 'sos darurat emergency bahaya tolong posko',
    icon: Icons.emergency_outlined,
    color: Color(0xFFDC2626),
  ),
  _AppActionItem(
    id: 'route',
    title: 'Perencana Rute Ramah Disabilitas',
    subtitle: 'Tentukan titik awal dan tujuan dengan jalur bebas tangga',
    keywords: 'rute navigasi arah jalan jalur kursi roda',
    icon: Icons.alt_route,
    color: Color(0xFF0D9488),
  ),
  _AppActionItem(
    id: 'profile_disability',
    title: 'Pengaturan Profil Disabilitas',
    subtitle: 'Sesuaikan mode kontras tinggi, audio, atau target sentuh',
    keywords: 'profil disabilitas netra fisik dengar pengaturan mode',
    icon: Icons.accessible_forward,
    color: AppColors.primary,
  ),
];

class _GlobalSearchSheet extends StatefulWidget {
  final ValueChanged<CampusLocation> onSelectLocation;
  final ValueChanged<String> onSelectAction;

  const _GlobalSearchSheet({
    required this.onSelectLocation,
    required this.onSelectAction,
  });

  @override
  State<_GlobalSearchSheet> createState() => _GlobalSearchSheetState();
}

class _GlobalSearchSheetState extends State<_GlobalSearchSheet> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';
  String _category = 'all'; // 'all' | 'services' | 'rooms'

  static const _quickTags = [
    'Pendamping',
    'Toilet Difabel',
    'AI Konversi',
    'Lapor Rusak',
    'Ruang Dosen',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final map = context.watch<MapController>();
    final q = _query.trim().toLowerCase();

    final matchedActions = _globalAppActions.where((item) {
      if (_category == 'rooms') return false;
      if (q.isEmpty) return true;
      return '${item.title} ${item.subtitle} ${item.keywords}'
          .toLowerCase()
          .contains(q);
    }).toList();

    final matchedRooms = map.roomLocations.where((l) {
      if (_category == 'services') return false;
      if (q.isEmpty) return true;
      final text =
          '${l.name} ${l.shortName} ${l.building} lantai ${l.floor} ${l.hasRamp ? 'ramp' : ''} ${l.hasLift ? 'lift' : ''} ${l.hasAccessibleToilet ? 'toilet difabel' : ''}'
              .toLowerCase();
      return text.contains(q);
    }).toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.82,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Pencarian Terpadu Difa+',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          const Text(
            'Cari layanan pendamping, fitur AI, pelaporan, atau info ruangan',
            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            onChanged: (val) => setState(() => _query = val),
            decoration: InputDecoration(
              hintText: 'Ketik layanan, fitur, atau nama ruangan...',
              prefixIcon: const Icon(Icons.search, color: AppColors.primary),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _controller.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    const BorderSide(color: AppColors.primary, width: 2),
              ),
              filled: true,
              fillColor: AppColors.surfaceTint,
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: _category == 'all',
                  onSelected: (_) => setState(() => _category = 'all'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Layanan & Fitur'),
                  selected: _category == 'services',
                  onSelected: (_) => setState(() => _category = 'services'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Info Ruangan'),
                  selected: _category == 'rooms',
                  onSelected: (_) => setState(() => _category = 'rooms'),
                ),
              ],
            ),
          ),
          if (q.isEmpty) ...[
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final tag in _quickTags) ...[
                    ActionChip(
                      label: Text(tag, style: const TextStyle(fontSize: 12)),
                      backgroundColor: AppColors.surfaceTint,
                      side: BorderSide.none,
                      onPressed: () {
                        _controller.text = tag;
                        setState(() => _query = tag);
                      },
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          Expanded(
            child: (matchedActions.isEmpty && matchedRooms.isEmpty)
                ? const Center(
                    child: Text('Tidak ada layanan atau ruangan yang cocok.'),
                  )
                : ListView(
                    children: [
                      if (matchedActions.isNotEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 6),
                          child: Text(
                            'LAYANAN & AKSI CEPAT',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        for (final action in matchedActions)
                          Card(
                            elevation: 0,
                            margin: const EdgeInsets.only(bottom: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: const BorderSide(color: AppColors.border),
                            ),
                            child: ListTile(
                              leading: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: action.color.withAlpha(31),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(action.icon, color: action.color),
                              ),
                              title: Text(
                                action.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              subtitle: Text(
                                action.subtitle,
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: const Icon(Icons.arrow_forward_ios,
                                  size: 14),
                              onTap: () => widget.onSelectAction(action.id),
                            ),
                          ),
                      ],
                      if (matchedRooms.isNotEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.only(top: 8, bottom: 6),
                          child: Text(
                            'DETAIL FASILITAS & RUANGAN',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        for (final loc in matchedRooms.take(12))
                          ListTile(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 4),
                            leading: CircleAvatar(
                              backgroundColor: AppColors.surfaceTint,
                              child: Icon(
                                _iconForLocation(loc),
                                color: AppColors.primary,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              loc.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            subtitle:
                                Text('${loc.building} • Lantai ${loc.floor}'),
                            trailing: const Text(
                              'Cek Info',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                            onTap: () => widget.onSelectLocation(loc),
                          ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _FacilityDetailSheet extends StatelessWidget {
  final CampusLocation location;
  final VoidCallback onNavigateToMap;
  final VoidCallback onReportIssue;

  const _FacilityDetailSheet({
    required this.location,
    required this.onNavigateToMap,
    required this.onReportIssue,
  });

  @override
  Widget build(BuildContext context) {
    final isAccessible = location.isWheelchairAccessible;
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.surfaceTint,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  _iconForLocation(location),
                  color: AppColors.primary,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isAccessible
                            ? const Color(0xFFDCFCE7)
                            : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isAccessible
                            ? 'Ramah Kursi Roda • Siap Digunakan'
                            : 'Akses Terbatas',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isAccessible
                              ? const Color(0xFF15803D)
                              : const Color(0xFFB45309),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      location.name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${location.building} • Lantai ${location.floor}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceTint,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Deskripsi Aksesibilitas',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.volume_up, size: 18),
                      label: const Text('Bacakan'),
                      onPressed: () =>
                          TtsService.instance.speak(location.audioDescription),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  location.audioDescription,
                  style: const TextStyle(fontSize: 13.5, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _featureBadge(
                icon: Icons.accessible,
                label: 'Akses Ramp',
                available: location.hasRamp,
              ),
              _featureBadge(
                icon: Icons.elevator,
                label: 'Akses Lift',
                available: location.hasLift,
              ),
              _featureBadge(
                icon: Icons.wc,
                label: 'Toilet Difabel',
                available: location.hasAccessibleToilet,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.flag_outlined, size: 18),
                  label: const Text('Lapor Kendala'),
                  onPressed: onReportIssue,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.directions, size: 18),
                  label: const Text('Pandu ke Lokasi'),
                  onPressed: onNavigateToMap,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _featureBadge({
    required IconData icon,
    required String label,
    required bool available,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: available ? const Color(0xFFEFF6FF) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: available ? const Color(0xFFBFDBFE) : AppColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            available ? Icons.check_circle : Icons.remove_circle_outline,
            size: 15,
            color: available ? AppColors.primary : AppColors.textSecondary,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: available ? AppColors.primaryDark : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickNavigationSheet extends StatefulWidget {
  final void Function(String startId, CampusLocation destLocation) onStartRoute;

  const _QuickNavigationSheet({required this.onStartRoute});

  @override
  State<_QuickNavigationSheet> createState() => _QuickNavigationSheetState();
}

class _QuickNavigationSheetState extends State<_QuickNavigationSheet> {
  String? _selectedStartId;
  CampusLocation? _selectedDestination;

  @override
  void initState() {
    super.initState();
    final map = context.read<MapController>();
    if (map.startLocations.isNotEmpty) {
      _selectedStartId = map.startLocations.first.id;
    }
  }

  @override
  Widget build(BuildContext context) {
    final map = context.watch<MapController>();
    final startLocations = map.startLocations;
    final destinations = map.roomLocations;

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Mulai Navigasi Cepat',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            'Pilih titik awal dan ruangan tujuan untuk rute ramah disabilitas.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 20),
          const Text(
            'Lokasi Saat Ini / Titik Awal',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _selectedStartId,
            isExpanded: true,
            decoration: InputDecoration(
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            items: startLocations
                .map((s) => DropdownMenuItem(
                      value: s.id,
                      child: Text('${s.name} (${s.building} Lt ${s.floor})'),
                    ))
                .toList(),
            onChanged: (val) => setState(() => _selectedStartId = val),
          ),
          const SizedBox(height: 16),
          const Text(
            'Tujuan Ruangan / Fasilitas',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<CampusLocation>(
            initialValue: _selectedDestination,
            isExpanded: true,
            hint: const Text('Pilih tujuan...'),
            decoration: InputDecoration(
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            items: destinations
                .map((d) => DropdownMenuItem(
                      value: d,
                      child: Text('${d.name} (${d.building} Lt ${d.floor})'),
                    ))
                .toList(),
            onChanged: (val) => setState(() => _selectedDestination = val),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.navigation),
              label: const Text('Mulai Navigasi Peta'),
              onPressed:
                  (_selectedStartId != null && _selectedDestination != null)
                      ? () => widget.onStartRoute(
                          _selectedStartId!, _selectedDestination!)
                      : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _AllFacilitiesSheet extends StatefulWidget {
  final ValueChanged<CampusLocation> onSelectLocation;

  const _AllFacilitiesSheet({required this.onSelectLocation});

  @override
  State<_AllFacilitiesSheet> createState() => _AllFacilitiesSheetState();
}

class _AllFacilitiesSheetState extends State<_AllFacilitiesSheet> {
  String _filterType = 'all';
  int? _selectedFloor;

  @override
  Widget build(BuildContext context) {
    final map = context.watch<MapController>();
    final all = map.roomLocations;

    final filtered = all.where((l) {
      if (_selectedFloor != null && l.floor != _selectedFloor) return false;
      if (_filterType == 'ramp') return l.hasRamp;
      if (_filterType == 'lift') return l.hasLift;
      if (_filterType == 'toilet') return l.hasAccessibleToilet;
      return true;
    }).toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.82,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Direktori Aksesibilitas Kampus',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          const Text(
            'Pilih ruangan untuk melihat detail kelengkapan & audio deskripsi.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Semua Lantai'),
                  selected: _selectedFloor == null,
                  onSelected: (_) => setState(() => _selectedFloor = null),
                ),
                const SizedBox(width: 6),
                for (final f in map.floors) ...[
                  ChoiceChip(
                    label: Text('Lt $f'),
                    selected: _selectedFloor == f,
                    onSelected: (_) => setState(() => _selectedFloor = f),
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Semua Akses'),
                  selected: _filterType == 'all',
                  onSelected: (_) => setState(() => _filterType = 'all'),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Akses Ramp'),
                  selected: _filterType == 'ramp',
                  onSelected: (_) => setState(() => _filterType = 'ramp'),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Dekat Lift'),
                  selected: _filterType == 'lift',
                  onSelected: (_) => setState(() => _filterType = 'lift'),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Toilet Difabel'),
                  selected: _filterType == 'toilet',
                  onSelected: (_) => setState(() => _filterType = 'toilet'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Text('Tidak ada fasilitas pada filter ini.'),
                  )
                : ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final loc = filtered[index];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.surfaceTint,
                          child: Icon(
                            _iconForLocation(loc),
                            color: AppColors.primary,
                          ),
                        ),
                        title: Text(
                          loc.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${loc.building} • Lantai ${loc.floor}',
                        ),
                        trailing: Wrap(
                          spacing: 4,
                          children: [
                            if (loc.hasRamp)
                              const Chip(
                                label: Text('Ramp',
                                    style: TextStyle(fontSize: 10)),
                                visualDensity: VisualDensity.compact,
                              ),
                            if (loc.hasLift)
                              const Chip(
                                label: Text('Lift',
                                    style: TextStyle(fontSize: 10)),
                                visualDensity: VisualDensity.compact,
                              ),
                            if (loc.hasAccessibleToilet)
                              const Chip(
                                label: Text('Toilet',
                                    style: TextStyle(fontSize: 10)),
                                visualDensity: VisualDensity.compact,
                              ),
                          ],
                        ),
                        onTap: () => widget.onSelectLocation(loc),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------- Helper & Widget kecil

IconData _iconForLocation(CampusLocation location) {
  final id = location.id.toLowerCase();
  final name = location.name.toLowerCase();
  if (id.contains('toilet') || name.contains('toilet')) return Icons.wc;
  if (id.contains('emergency') || name.contains('emergency')) {
    return Icons.emergency;
  }
  if (id.contains('dosen') || name.contains('dosen')) return Icons.co_present;
  if (id.contains('prodi') || name.contains('prodi')) return Icons.school;
  if (id.contains('perpustakaan')) return Icons.local_library;
  if (id.contains('kantin')) return Icons.restaurant;
  if (id.contains('uld')) return Icons.support_agent;
  if (id.contains('gerbang') || id.contains('pintu')) {
    return Icons.door_front_door;
  }
  return Icons.apartment;
}

class _SearchBar extends StatelessWidget {
  final VoidCallback onTap;

  const _SearchBar({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: 'Cari layanan, fitur AI, pendamping, atau ruangan',
      onTap: onTap,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(Icons.search, color: AppColors.primary),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Cari layanan, pendamping, AI, atau info ruang...',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13.5),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceTint,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Cepat',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: label,
      onTap: onTap,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          width: 84,
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: color.withAlpha(31),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IllustratedBanner extends StatelessWidget {
  const _IllustratedBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 150,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFDCEBFF), Color(0xFFC9E0FF)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        children: [
          Expanded(
            flex: 5,
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Setiap orang berhak mengakses layanan kampus dengan mudah.',
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.primaryDark,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: SceneIllustration(variant: SceneVariant.banner),
          ),
        ],
      ),
    );
  }
}

class _ModeInfo extends StatelessWidget {
  final String text;

  const _ModeInfo({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceTint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ExcludeSemantics(
            child: Icon(Icons.tune, size: 20, color: AppColors.primary),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _FacilityCard extends StatelessWidget {
  final CampusLocation location;
  final VoidCallback onTap;

  const _FacilityCard({required this.location, required this.onTap});

  String get _accessBadge {
    if (location.hasRamp && location.hasLift) return 'Ramp & Lift';
    if (location.hasRamp) return 'Akses Ramp';
    if (location.hasLift) return 'Dekat Lift';
    return 'Aksesibel';
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      excludeSemantics: true,
      label:
          '${location.name}, lantai ${location.floor}, $_accessBadge. Ketuk untuk detail',
      onTap: onTap,
      child: SizedBox(
        width: 168,
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      Container(
                        height: 82,
                        width: double.infinity,
                        color: AppColors.surfaceTint,
                        child: Icon(
                          _iconForLocation(location),
                          size: 38,
                          color: AppColors.primary,
                        ),
                      ),
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: const Color(0xFF16A34A),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha(235),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _accessBadge,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            location.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              height: 1.2,
                            ),
                          ),
                          const Spacer(),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Lantai ${location.floor}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              const Text(
                                'Detail',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CompleteProfileBanner extends StatelessWidget {
  final List<String> missing;
  final VoidCallback onComplete;
  final VoidCallback onDismiss;

  const _CompleteProfileBanner({
    required this.missing,
    required this.onComplete,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    const amber = Color(0xFFB45309);
    return Semantics(
      container: true,
      label: 'Lengkapi profil kamu. Belum diisi: ${missing.join(', ')}',
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 4, 14),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF3C7),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFFCD34D)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const ExcludeSemantics(
                  child: Icon(Icons.info_outline, color: amber),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Lengkapi profil kamu',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  tooltip: 'Tutup',
                  onPressed: onDismiss,
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 34, right: 12),
              child: Text('Belum diisi: ${missing.join(', ')}.'),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(left: 34),
              child: ElevatedButton(
                onPressed: onComplete,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                ),
                child: const Text('Lengkapi sekarang'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow {
  final String label;
  final String value;
  final bool warn;

  const _InfoRow(this.label, this.value, {this.warn = false});
}

class _InfoCard extends StatelessWidget {
  final List<_InfoRow> rows;

  const _InfoCard({required this.rows});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 104,
                    child: Text(
                      r.label,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      r.value,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: r.warn ? const Color(0xFFB45309) : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final List<Widget> children;

  const _MenuCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}