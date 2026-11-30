import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/companion_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/accessible_button.dart';
import '../../core/widgets/accessible_text_field.dart';
import '../../core/widgets/error_banner.dart';
import '../../core/widgets/student_profile_sheet.dart';
import '../../models/user_account.dart';

class CompanionsPage extends StatefulWidget {
  const CompanionsPage({super.key});

  @override
  State<CompanionsPage> createState() => _CompanionsPageState();
}

class _CompanionsPageState extends State<CompanionsPage> {
  static const List<String> _quickNeeds = [
    'Pendampingan Mobilitas Kampus',
    'Pendampingan Kelas & Catatan',
    'Bantuan Akses Perpustakaan / Admin',
    'Pendampingan Ujian',
  ];

  static const List<String> _quickLocations = [
    'Gedung FPMIPA',
    'Perpustakaan Pusat',
    'Gedung Isola / Rektorat',
    'Gerbang Utama Kampus',
  ];

  final TextEditingController _needsController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  String? _localError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadData();
    });
  }

  @override
  void dispose() {
    _needsController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  UserAccount? _currentAccount(BuildContext context) {
    return context.read<AuthController>().currentAccount;
  }

  String? _currentUid(BuildContext context) {
    final auth = context.read<AuthController>();
    return auth.sessionToken?.uid ?? auth.currentAccount?.uid;
  }

  void _loadData() {
    final account = _currentAccount(context);
    final uid = _currentUid(context);
    if (account == null || uid == null || uid.isEmpty) return;

    final companionController = context.read<CompanionController>();
    if (account.role == UserRole.pendamping) {
      companionController.loadCompanionTasks(uid);
    } else {
      companionController.loadStudentRequests(uid);
    }
  }

  String _formatDateIndonesian(DateTime date) {
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final dayName = days[date.weekday - 1];
    final monthName = months[date.month - 1];
    return '$dayName, ${date.day} $monthName ${date.year}';
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute WIB';
  }

  Future<void> _pickScheduleDateTime() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 90)),
      helpText: 'Pilih Tanggal Pendampingan',
      cancelText: 'Batal',
      confirmText: 'Lanjut Pilih Jam',
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
      helpText: 'Pilih Waktu Pendampingan',
      cancelText: 'Batal',
      confirmText: 'Selesai',
    );
    if (pickedTime == null || !mounted) return;

    setState(() {
      _selectedDate = pickedDate;
      _selectedTime = pickedTime;
      _localError = null;
    });
  }

  Future<void> _submitRequest() async {
    final uid = _currentUid(context) ?? '';
    final needs = _needsController.text.trim();
    final location = _locationController.text.trim();

    if (uid.isEmpty) {
      setState(() => _localError = 'Sesi pengguna tidak ditemukan.');
      return;
    }
    if (needs.isEmpty) {
      setState(() => _localError = 'Kebutuhan pendampingan wajib diisi.');
      return;
    }
    if (_selectedDate == null || _selectedTime == null) {
      setState(() => _localError = 'Pilih tanggal dan waktu pendampingan terlebih dahulu.');
      return;
    }
    if (location.isEmpty) {
      setState(() => _localError = 'Lokasi pertemuan di kampus wajib diisi.');
      return;
    }

    final formattedSchedule =
        '${_formatDateIndonesian(_selectedDate!)} • ${_formatTime(_selectedTime!)} — $location';

    setState(() => _localError = null);

    final ok = await context.read<CompanionController>().submitRequest(
          studentUid: uid,
          needs: needs,
          schedule: formattedSchedule,
        );

    if (!mounted) return;
    if (ok) {
      _needsController.clear();
      _locationController.clear();
      setState(() {
        _selectedDate = null;
        _selectedTime = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengajuan pendampingan berhasil dikirim.')),
      );
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'menunggu':
        return Colors.orange;
      case 'dicocokkan':
        return Colors.blue;
      case 'selesai':
        return Colors.green;
      case 'dibatalkan':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'menunggu':
        return 'Menunggu Pendamping';
      case 'dicocokkan':
        return 'Diterima Pendamping';
      case 'selesai':
        return 'Selesai';
      case 'dibatalkan':
        return 'Dibatalkan';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final companionController = context.watch<CompanionController>();
    final account = auth.currentAccount;
    final uid = _currentUid(context) ?? '';

    if (account == null || uid.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Layanan Pendamping')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.lock_outline, size: 64, color: AppColors.primary),
                const SizedBox(height: 16),
                Text(
                  'Login Diperlukan',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Anda harus masuk terlebih dahulu untuk mengakses layanan pendamping dan mengajukan bantuan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 24),
                AccessibleButton(
                  label: 'Masuk ke Akun',
                  icon: Icons.login,
                  onPressed: () => Navigator.of(context).pushNamed('/login'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final isPendamping = account.role == UserRole.pendamping;
    final isLoading = companionController.status == CompanionLoadStatus.loading;

    return Scaffold(
      appBar: AppBar(
          title: Text(isPendamping ? 'Tugas Pendampingan' : 'Layanan Pendamping')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => _loadData(),
          child: isPendamping
              ? _buildPendampingView(companionController, uid, isLoading)
              : _buildMahasiswaView(companionController, uid, isLoading),
        ),
      ),
    );
  }

  Widget _buildMahasiswaView(
      CompanionController controller, String uid, bool isLoading) {
    final hasDateTime = _selectedDate != null && _selectedTime != null;
    final schedulePreview = hasDateTime
        ? '${_formatDateIndonesian(_selectedDate!)} • ${_formatTime(_selectedTime!)}'
        : 'Ketuk untuk pilih tanggal & waktu';

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ajukan Pendamping',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              const Text(
                'Pilih jenis kebutuhan cepat:',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _quickNeeds.map((need) {
                  final isSelected = _needsController.text == need;
                  return ChoiceChip(
                    label: Text(need),
                    selected: isSelected,
                    selectedColor: AppColors.primary.withAlpha(50),
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _needsController.text = need);
                      }
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              AccessibleTextField(
                labelAbove: true,
                label: 'Kebutuhan Pendampingan',
                hintText: 'Contoh: Pendampingan mobilitas ke Gedung A',
                prefixIcon: Icons.volunteer_activism_outlined,
                controller: _needsController,
              ),
              const SizedBox(height: 14),

              // Pemilih Kalender & Waktu (Pop-up)
              Text(
                'Tanggal & Waktu Pendampingan',
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: _pickScheduleDateTime,
                borderRadius: BorderRadius.circular(AppTheme.radius),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                  decoration: BoxDecoration(
                    color: hasDateTime ? AppColors.surfaceTint : Colors.white,
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                    border: Border.all(
                      color: hasDateTime ? AppColors.primary : AppColors.border,
                      width: hasDateTime ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.event_available,
                        color: hasDateTime
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          schedulePreview,
                          style: TextStyle(
                            fontWeight:
                                hasDateTime ? FontWeight.w700 : FontWeight.w400,
                            color: hasDateTime
                                ? AppColors.primaryDark
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const Icon(Icons.keyboard_arrow_down,
                          color: AppColors.textSecondary),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Lokasi Kampus
              AccessibleTextField(
                labelAbove: true,
                label: 'Lokasi Pertemuan di Kampus',
                hintText: 'Contoh: Lobi Gedung FPMIPA Lt. 1',
                prefixIcon: Icons.location_on_outlined,
                controller: _locationController,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _quickLocations.map((loc) {
                  return ActionChip(
                    label: Text(loc, style: const TextStyle(fontSize: 12)),
                    onPressed: () =>
                        setState(() => _locationController.text = loc),
                  );
                }).toList(),
              ),

              if (_localError != null) ...[
                const SizedBox(height: 12),
                ErrorBanner(message: _localError!),
              ] else if (controller.errorMessage != null) ...[
                const SizedBox(height: 12),
                ErrorBanner(message: controller.errorMessage!),
              ],
              const SizedBox(height: 16),
              AccessibleButton(
                label: 'Kirim Pengajuan',
                icon: Icons.send_outlined,
                isLoading: isLoading,
                onPressed: _submitRequest,
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Text(
          'Riwayat Pengajuan Saya',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        if (isLoading && controller.requests.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (controller.requests.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: const Text(
              'Belum ada riwayat pengajuan pendampingan.',
              textAlign: TextAlign.center,
            ),
          )
        else
          ...controller.requests.map((req) {
            final color = _statusColor(req.status);
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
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
                            req.needs,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 15),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: color.withAlpha(30),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _statusLabel(req.status),
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.schedule,
                            size: 14, color: AppColors.textSecondary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            req.schedule,
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                    if (req.companionUid != null &&
                        req.companionUid!.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      const Row(
                        children: [
                          Icon(Icons.verified_user,
                              size: 14, color: Color(0xFF0D9488)),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Relawan pendamping sudah menerima permintaanmu',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF0F766E),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => showUserProfileSheet(
                          context,
                          uid: req.companionUid!,
                          sheetTitle: 'Profil Relawan Pendamping',
                          accentColor: const Color(0xFF0D9488),
                        ),
                        icon: const Icon(Icons.badge_outlined, size: 18),
                        label: const Text('Lihat Profil & Kontak Pendamping'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF0F766E),
                          side: const BorderSide(color: Color(0xFF0D9488)),
                          minimumSize: const Size(double.infinity, 38),
                        ),
                      ),
                    ],
                    if (req.isMenunggu) ...[
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: OutlinedButton.icon(
                          onPressed: () => controller.updateRequestStatus(
                            requestId: req.id,
                            newStatus: 'dibatalkan',
                            currentUid: uid,
                            isCompanion: false,
                          ),
                          icon: const Icon(Icons.cancel_outlined,
                              size: 16, color: Colors.red),
                          label: const Text('Batalkan',
                              style: TextStyle(color: Colors.red)),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.red),
                            minimumSize: const Size(0, 36),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildPendampingView(
      CompanionController controller, String uid, bool isLoading) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Permintaan Masuk dari Mahasiswa (${controller.openRequests.length})',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (controller.openRequests.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: const Text(
              'Tidak ada permintaan baru yang menunggu saat ini.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          )
        else
          ...controller.openRequests.map((req) {
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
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
                            req.needs,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 15),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.orange.withAlpha(30),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Baru',
                            style: TextStyle(
                              color: Colors.orange,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('Jadwal & Lokasi: ${req.schedule}',
                        style: const TextStyle(fontSize: 13)),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => showStudentProfileSheet(
                        context,
                        studentUid: req.studentUid,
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
                        onPressed: () async {
                          final ok = await controller.acceptRequest(
                            requestId: req.id,
                            companionUid: uid,
                          );
                          if (!mounted) return;
                          if (ok) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    'Permintaan berhasil diterima (ACC)!'),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.check_circle, size: 18),
                        label: const Text('Terima Permintaan (ACC)'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0D9488),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 42),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 24),
        Text(
          'Tugas Pendampingan Saya (${controller.requests.length})',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        if (isLoading && controller.requests.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (controller.requests.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: const Text(
              'Belum ada tugas pendampingan yang Anda terima.',
              textAlign: TextAlign.center,
            ),
          )
        else
          ...controller.requests.map((req) {
            final color = _statusColor(req.status);
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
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
                            req.needs,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 15),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: color.withAlpha(30),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _statusLabel(req.status),
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('Jadwal: ${req.schedule}',
                        style: const TextStyle(fontSize: 13)),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => showStudentProfileSheet(
                        context,
                        studentUid: req.studentUid,
                      ),
                      icon: const Icon(Icons.person_search_outlined, size: 18),
                      label: const Text('Lihat Profil Mahasiswa'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 38),
                      ),
                    ),
                    if (req.isDicocokkan) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => controller.updateRequestStatus(
                            requestId: req.id,
                            newStatus: 'selesai',
                            currentUid: uid,
                            isCompanion: true,
                          ),
                          icon: const Icon(Icons.check_circle_outline,
                              size: 16),
                          label: const Text('Tandai Selesai'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 38),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}