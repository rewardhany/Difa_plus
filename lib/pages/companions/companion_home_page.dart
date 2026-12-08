import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/companion_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/auth_flow.dart';
import '../../core/widgets/accessible_button.dart';
import '../../core/widgets/difa_logo.dart';
import '../../core/widgets/error_banner.dart';
import '../../core/widgets/liquid_glass_nav_bar.dart';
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
      extendBody: true,
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: LiquidGlassNavBar(
        currentIndex: _tab,
        onTap: (i) => setState(() => _tab = i),
        accentColor: const Color(0xFF0D9488),
        items: const [
          LiquidNavItem(
            icon: Icons.volunteer_activism_outlined,
            selectedIcon: Icons.volunteer_activism,
            label: 'Tugas',
          ),
          LiquidNavItem(
            icon: Icons.map_outlined,
            selectedIcon: Icons.map_rounded,
            label: 'Peta',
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
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 108),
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

  static const List<String> _days = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
  ];

  static const List<String> _categories = [
    'Semua Kategori',
    'Fisik',
    'Netra',
    'Rungu/Wicara',
  ];

  String _formatTime(TimeOfDay time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  void _showAddAvailabilityDialog(
    BuildContext context, {
    required String companionUid,
    required String companionName,
  }) {
    final Set<String> selectedDays = {_days.first};
    TimeOfDay startTime = const TimeOfDay(hour: 8, minute: 0);
    TimeOfDay endTime = const TimeOfDay(hour: 11, minute: 0);
    String selectedCategory = _categories.first;
    String? modalError;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final controller = ctx.watch<CompanionController>();
            final isSaving = controller.status == CompanionLoadStatus.loading;
            final allSelected = selectedDays.length == _days.length;

            Future<void> pickStartTime() async {
              final picked = await showTimePicker(
                context: ctx,
                initialTime: startTime,
                helpText: 'Pilih Jam Mulai Tersedia',
                cancelText: 'Batal',
                confirmText: 'Pilih',
              );
              if (picked == null) return;
              setModalState(() {
                startTime = picked;
                modalError = null;
                final startMin = picked.hour * 60 + picked.minute;
                final endMin = endTime.hour * 60 + endTime.minute;
                if (endMin <= startMin) {
                  final nextHour = (picked.hour + 2).clamp(0, 23);
                  endTime = TimeOfDay(hour: nextHour, minute: picked.minute);
                }
              });
            }

            Future<void> pickEndTime() async {
              final picked = await showTimePicker(
                context: ctx,
                initialTime: endTime,
                helpText: 'Pilih Jam Selesai Tersedia',
                cancelText: 'Batal',
                confirmText: 'Pilih',
              );
              if (picked == null) return;
              setModalState(() {
                endTime = picked;
                modalError = null;
              });
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.event_available,
                          color: Color(0xFF0D9488)),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Atur Jadwal Ketersediaan',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(sheetCtx).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Centang satu atau lebih hari yang tersedia, lalu tentukan rentang jamnya.',
                    style:
                        TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Hari Tersedia (${selectedDays.length} dipilih)',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: const Size(0, 30),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () {
                          setModalState(() {
                            modalError = null;
                            if (allSelected) {
                              selectedDays.clear();
                            } else {
                              selectedDays.addAll(_days);
                            }
                          });
                        },
                        child: Text(
                          allSelected ? 'Hapus Semua' : 'Pilih Semua',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF0F766E),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _days.map((d) {
                      final isChecked = selectedDays.contains(d);
                      return FilterChip(
                        label: Text(d),
                        selected: isChecked,
                        checkmarkColor: const Color(0xFF0F766E),
                        selectedColor: const Color(0xFF0D9488).withAlpha(45),
                        onSelected: (checked) {
                          setModalState(() {
                            modalError = null;
                            if (checked) {
                              selectedDays.add(d);
                            } else {
                              selectedDays.remove(d);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Rentang Jam Tersedia',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _TimePickerBox(
                          label: 'Jam Mulai',
                          timeText: '${_formatTime(startTime)} WIB',
                          onTap: pickStartTime,
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        child: Icon(Icons.arrow_forward,
                            size: 20, color: AppColors.textSecondary),
                      ),
                      Expanded(
                        child: _TimePickerBox(
                          label: 'Jam Selesai',
                          timeText: '${_formatTime(endTime)} WIB',
                          onTap: pickEndTime,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Kategori Disabilitas yang Didampingi',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _categories.map((cat) {
                      return ChoiceChip(
                        label: Text(cat),
                        selected: selectedCategory == cat,
                        selectedColor: const Color(0xFF0D9488).withAlpha(45),
                        onSelected: (_) =>
                            setModalState(() => selectedCategory = cat),
                      );
                    }).toList(),
                  ),
                  if (modalError != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      modalError!,
                      style: const TextStyle(
                        color: Colors.red,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: isSaving
                          ? null
                          : () async {
                              if (selectedDays.isEmpty) {
                                setModalState(() {
                                  modalError =
                                      'Centang minimal 1 hari tersedia terlebih dahulu.';
                                });
                                return;
                              }

                              final startMin =
                                  startTime.hour * 60 + startTime.minute;
                              final endMin = endTime.hour * 60 + endTime.minute;
                              if (endMin <= startMin) {
                                setModalState(() {
                                  modalError =
                                      'Jam selesai harus lebih akhir dari jam mulai.';
                                });
                                return;
                              }

                              final orderedDays = _days
                                  .where((d) => selectedDays.contains(d))
                                  .toList();
                              final formattedSlot =
                                  '${_formatTime(startTime)} - ${_formatTime(endTime)} WIB';

                              final ok = await context
                                  .read<CompanionController>()
                                  .addAvailabilities(
                                    companionUid: companionUid,
                                    companionName: companionName,
                                    days: orderedDays,
                                    timeSlot: formattedSlot,
                                    supportedCategory: selectedCategory,
                                  );
                              if (!context.mounted) return;
                              if (ok) {
                                Navigator.of(sheetCtx).pop();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '${orderedDays.length} jadwal ketersediaan berhasil disimpan!',
                                    ),
                                  ),
                                );
                              } else {
                                Navigator.of(sheetCtx).pop();
                              }
                            },
                      icon: const Icon(Icons.save_outlined),
                      label: Text(
                        selectedDays.length > 1
                            ? 'Simpan ${selectedDays.length} Jadwal'
                            : 'Simpan Jadwal',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0D9488),
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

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
    final availabilities = companionController.myAvailabilities;
    final activeTasks = tasks.where((t) => t.isDicocokkan).toList();
    final completedCount = tasks.where((t) => t.isSelesai).length;
    final isLoading = companionController.status == CompanionLoadStatus.loading;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () async => onRefresh(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 108),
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
              'Relawan Pendamping • Atur jadwal ketersediaan & pantau tugas',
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
                    'Atur jadwal ketersediaanmu agar sistem otomatis mencocokkan pengajuan mahasiswa yang sesuai.',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _StatPill(
                        label: 'Slot Jadwal',
                        count: availabilities.length,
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
                    icon: Icons.event_available_outlined,
                    label: 'Tambah Jadwal',
                    color: const Color(0xFF0D9488),
                    onTap: () => _showAddAvailabilityDialog(
                      context,
                      companionUid: uid,
                      companionName: fullName,
                    ),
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

            if (companionController.errorMessage != null) ...[
              ErrorBanner(message: companionController.errorMessage!),
              const SizedBox(height: 12),
            ],

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Jadwal Ketersediaan (${availabilities.length})',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                TextButton.icon(
                  onPressed: () => _showAddAvailabilityDialog(
                    context,
                    companionUid: uid,
                    companionName: fullName,
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Tambah'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (availabilities.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Belum ada jadwal ketersediaan yang diatur.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Tambahkan hari dan jam kosongmu agar otomatis dipasangkan dengan mahasiswa.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => _showAddAvailabilityDialog(
                        context,
                        companionUid: uid,
                        companionName: fullName,
                      ),
                      icon: const Icon(Icons.add_circle_outline, size: 18),
                      label: const Text('Atur Jadwal Sekarang'),
                    ),
                  ],
                ),
              )
            else
              ...availabilities.map(
                (slot) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                        color: const Color(0xFF0D9488).withAlpha(90)),
                  ),
                  child: ListTile(
                    leading: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0D9488).withAlpha(25),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.schedule,
                          color: Color(0xFF0F766E)),
                    ),
                    title: Text(
                      '${slot.day} • ${slot.timeSlot}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 14),
                    ),
                    subtitle: Text(
                      'Kategori: ${slot.supportedCategory}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: IconButton(
                      tooltip: 'Hapus jadwal ${slot.day}',
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () => companionController.deleteAvailability(
                        availabilityId: slot.id,
                        companionUid: uid,
                      ),
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 24),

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
            if (isLoading && openRequests.isEmpty && tasks.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (activeTasks.isEmpty)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Text(
                  'Belum ada tugas pendampingan aktif saat ini. Tugas yang cocok dengan jadwalmu akan langsung muncul di sini.',
                  textAlign: TextAlign.center,
                  style:
                      TextStyle(fontSize: 13, color: AppColors.textSecondary),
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

            if (openRequests.isNotEmpty) ...[
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Permintaan Belum Terjadwal (${openRequests.length})',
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
            ],
          ],
        ),
      ),
    );
  }
}

class _TimePickerBox extends StatelessWidget {
  final String label;
  final String timeText;
  final VoidCallback onTap;

  const _TimePickerBox({
    required this.label,
    required this.timeText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF0D9488).withAlpha(18),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF0D9488)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.access_time,
                    size: 16, color: Color(0xFF0F766E)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    timeText,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F766E),
                    ),
                  ),
                ),
              ],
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
                    'Menunggu',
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
                label: const Text('Ambil Tugas Ini'),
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
                    'Dicocokkan',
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