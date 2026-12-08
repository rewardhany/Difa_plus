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
    'Gedung G1 Lt. 1 (Pintu Utama)',
    'Gedung FPMIPA',
    'Perpustakaan Pusat',
    'Gerbang Utama Kampus',
  ];

  static const List<String> _days = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
  ];

  static const List<String> _categories = [
    'Fisik',
    'Netra',
    'Rungu/Wicara',
  ];

  final TextEditingController _needsController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  String? _selectedDay;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  String _selectedCategory = 'Fisik';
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

  String _formatTime(TimeOfDay time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  (TimeOfDay, TimeOfDay)? _parseTimeSlot(String slot) {
    final matches = RegExp(r'(\d{1,2}):(\d{2})').allMatches(slot).toList();
    if (matches.length < 2) return null;
    final sH = int.tryParse(matches[0].group(1)!) ?? 8;
    final sM = int.tryParse(matches[0].group(2)!) ?? 0;
    final eH = int.tryParse(matches[1].group(1)!) ?? 10;
    final eM = int.tryParse(matches[1].group(2)!) ?? 0;
    return (TimeOfDay(hour: sH, minute: sM), TimeOfDay(hour: eH, minute: eM));
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime ?? const TimeOfDay(hour: 8, minute: 0),
      helpText: 'Pilih Jam Mulai Pendampingan',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _startTime = picked;
      _localError = null;
      if (_endTime != null) {
        final sMin = picked.hour * 60 + picked.minute;
        final eMin = _endTime!.hour * 60 + _endTime!.minute;
        if (eMin <= sMin) {
          final nextHour = (picked.hour + 1).clamp(0, 23);
          _endTime = TimeOfDay(hour: nextHour, minute: picked.minute);
        }
      }
    });
  }

  Future<void> _pickEndTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _endTime ??
          TimeOfDay(
            hour: ((_startTime?.hour ?? 8) + 1).clamp(0, 23),
            minute: _startTime?.minute ?? 0,
          ),
      helpText: 'Pilih Jam Selesai Pendampingan',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _endTime = picked;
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
    if (_selectedDay == null || _startTime == null || _endTime == null) {
      setState(() => _localError =
          'Pilih hari, jam mulai, dan jam selesai pendampingan terlebih dahulu.');
      return;
    }
    final startMin = _startTime!.hour * 60 + _startTime!.minute;
    final endMin = _endTime!.hour * 60 + _endTime!.minute;
    if (endMin <= startMin) {
      setState(
          () => _localError = 'Jam selesai harus lebih akhir dari jam mulai.');
      return;
    }
    if (location.isEmpty) {
      setState(() => _localError = 'Lokasi pertemuan di kampus wajib diisi.');
      return;
    }

    final timeSlotString =
        '${_formatTime(_startTime!)} - ${_formatTime(_endTime!)} WIB';
    final formattedSchedule = '$_selectedDay • $timeSlotString — $location';

    setState(() => _localError = null);

    final controller = context.read<CompanionController>();
    final ok = await controller.submitRequest(
      studentUid: uid,
      needs: needs,
      schedule: formattedSchedule,
      day: _selectedDay,
      timeSlot: timeSlotString,
      neededCategory: _selectedCategory,
    );

    if (!mounted) return;
    if (ok) {
      _needsController.clear();
      _locationController.clear();
      setState(() {
        _selectedDay = null;
        _startTime = null;
        _endTime = null;
      });
      final latest =
          controller.requests.isNotEmpty ? controller.requests.first : null;
      final matched = latest != null && latest.isDicocokkan;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            matched
                ? 'Berhasil dicocokkan otomatis dengan relawan pendamping!'
                : 'Pengajuan terkirim (menunggu ketersediaan pendamping).',
          ),
        ),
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
        return 'Dicocokkan (Matched)';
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
    final currentSlotText = (_startTime != null && _endTime != null)
        ? '${_formatTime(_startTime!)} - ${_formatTime(_endTime!)} WIB'
        : '';

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (controller.allAvailabilities.isNotEmpty) ...[
          Text(
            'Jadwal Relawan Tersedia (${controller.allAvailabilities.length})',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'Ketuk jadwal di bawah untuk langsung mencocokkan otomatis:',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 86,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: controller.allAvailabilities.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, idx) {
                final slot = controller.allAvailabilities[idx];
                final isPicked =
                    _selectedDay == slot.day && currentSlotText == slot.timeSlot;
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    final parsed = _parseTimeSlot(slot.timeSlot);
                    setState(() {
                      _selectedDay = slot.day;
                      if (parsed != null) {
                        _startTime = parsed.$1;
                        _endTime = parsed.$2;
                      }
                      if (slot.supportedCategory != 'Semua Kategori') {
                        _selectedCategory = slot.supportedCategory;
                      }
                      _localError = null;
                    });
                  },
                  child: Container(
                    width: 215,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isPicked
                          ? AppColors.primary.withAlpha(25)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isPicked ? AppColors.primary : AppColors.border,
                        width: isPicked ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${slot.day} • ${slot.timeSlot}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${slot.companionName} (${slot.supportedCategory})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
        ],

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
                'Kategori Disabilitas:',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: _categories.map((cat) {
                  return ChoiceChip(
                    label: Text(cat),
                    selected: _selectedCategory == cat,
                    selectedColor: AppColors.primary.withAlpha(50),
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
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
                hintText: 'Contoh: Pendampingan mobilitas ke Gedung G1',
                prefixIcon: Icons.volunteer_activism_outlined,
                controller: _needsController,
              ),
              const SizedBox(height: 14),

              Text(
                'Hari Pendampingan',
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _days.map((d) {
                  return ChoiceChip(
                    label: Text(d),
                    selected: _selectedDay == d,
                    selectedColor: AppColors.primary.withAlpha(50),
                    onSelected: (_) => setState(() {
                      _selectedDay = d;
                      _localError = null;
                    }),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),

              Text(
                'Rentang Jam Pendampingan',
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _StudentTimeBox(
                      label: 'Jam Mulai',
                      value: _startTime != null
                          ? '${_formatTime(_startTime!)} WIB'
                          : 'Pilih jam',
                      selected: _startTime != null,
                      onTap: _pickStartTime,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: Icon(Icons.arrow_forward,
                        size: 20, color: AppColors.textSecondary),
                  ),
                  Expanded(
                    child: _StudentTimeBox(
                      label: 'Jam Selesai',
                      value: _endTime != null
                          ? '${_formatTime(_endTime!)} WIB'
                          : 'Pilih jam',
                      selected: _endTime != null,
                      onTap: _pickEndTime,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              AccessibleTextField(
                labelAbove: true,
                label: 'Lokasi Pertemuan di Kampus',
                hintText: 'Contoh: Lobi Gedung G1 Lt. 1',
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
                              'Relawan pendamping sudah dicocokkan dengan jadwalmu',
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
                                content: Text('Tugas pendampingan diambil!'),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.check_circle, size: 18),
                        label: const Text('Ambil Tugas Ini'),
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
              'Belum ada tugas pendampingan aktif.',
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

class _StudentTimeBox extends StatelessWidget {
  final String label;
  final String value;
  final bool selected;
  final VoidCallback onTap;

  const _StudentTimeBox({
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.surfaceTint : Colors.white,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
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
                Icon(
                  Icons.access_time,
                  size: 16,
                  color: selected ? AppColors.primary : AppColors.textSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                      color: selected
                          ? AppColors.primaryDark
                          : AppColors.textSecondary,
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