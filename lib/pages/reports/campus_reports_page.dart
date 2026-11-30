import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/report_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/accessible_button.dart';
import '../../core/widgets/accessible_text_field.dart';
import '../../core/widgets/error_banner.dart';
import '../../models/campus_report.dart';

class CampusReportsPage extends StatefulWidget {
  const CampusReportsPage({super.key});

  @override
  State<CampusReportsPage> createState() => _CampusReportsPageState();
}

class _CampusReportsPageState extends State<CampusReportsPage> {
  static const List<String> _categories = [
    'Fasilitas Fisik',
    'Akses Digital',
    'Layanan Kampus',
    'Lainnya',
  ];

  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  String _selectedCategory = _categories.first;
  String? _localError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final uid = _currentUid(context);
      if (uid != null && uid.isNotEmpty) {
        context.read<ReportController>().loadMyReports(uid);
      }
    });
  }

  @override
  void dispose() {
    _locationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String? _currentUid(BuildContext context) {
    final auth = context.read<AuthController>();
    return auth.sessionToken?.uid ?? auth.currentAccount?.uid;
  }

  Future<void> _submitReport() async {
    final uid = _currentUid(context) ?? '';
    final location = _locationController.text.trim();
    final description = _descriptionController.text.trim();

    if (uid.isEmpty) {
      setState(() => _localError = 'Sesi pengguna tidak ditemukan.');
      return;
    }
    if (location.isEmpty || description.isEmpty) {
      setState(
        () => _localError = 'Lokasi dan deskripsi hambatan wajib diisi.',
      );
      return;
    }

    setState(() => _localError = null);

    final ok = await context.read<ReportController>().submitReport(
          reporterUid: uid,
          category: _selectedCategory,
          locationName: location,
          description: description,
        );

    if (!mounted) return;
    if (ok) {
      _locationController.clear();
      _descriptionController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Laporan hambatan berhasil dikirim.')),
      );
    }
  }

  Color _statusColor(CampusReport report) {
    if (report.isBaru) return Colors.orange;
    if (report.isDiproses) return Colors.blue;
    return Colors.green;
  }

  String _statusLabel(CampusReport report) {
    if (report.isBaru) return 'Baru';
    if (report.isDiproses) return 'Diproses';
    if (report.isSelesai) return 'Selesai';
    return report.status;
  }

  @override
  Widget build(BuildContext context) {
    final reportController = context.watch<ReportController>();
    final uid = _currentUid(context) ?? '';
    final isLoading = reportController.status == ReportLoadStatus.loading;

    return Scaffold(
      appBar: AppBar(title: const Text('Lapor Hambatan')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            if (uid.isNotEmpty) {
              await reportController.loadMyReports(uid);
            }
          },
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Buat Laporan Baru',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedCategory,
                decoration: const InputDecoration(
                  labelText: 'Kategori Hambatan',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: _categories
                    .map(
                      (c) => DropdownMenuItem<String>(
                        value: c,
                        child: Text(c),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedCategory = val);
                },
              ),
              const SizedBox(height: 12),
              AccessibleTextField(
                label: 'Lokasi',
                hintText: 'Contoh: Gedung A Lantai 2 / Lift Barat',
                prefixIcon: Icons.location_on_outlined,
                controller: _locationController,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi Hambatan',
                  hintText: 'Jelaskan kendala aksesibilitas yang ditemukan...',
                  alignLabelWithHint: true,
                ),
              ),
              if (_localError != null) ...[
                const SizedBox(height: 12),
                ErrorBanner(message: _localError!),
              ] else if (reportController.errorMessage != null) ...[
                const SizedBox(height: 12),
                ErrorBanner(message: reportController.errorMessage!),
              ],
              const SizedBox(height: 16),
              AccessibleButton(
                label: 'Kirim Laporan',
                icon: Icons.send_outlined,
                isLoading: isLoading,
                onPressed: _submitReport,
              ),
              const SizedBox(height: 28),
              Text(
                'Riwayat Laporan Saya',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              if (isLoading && reportController.myReports.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (reportController.myReports.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Text(
                    'Belum ada laporan yang dikirim.',
                    textAlign: TextAlign.center,
                  ),
                )
              else
                ...reportController.myReports.map((report) {
                  final color = _statusColor(report);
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
                                  report.locationName.isNotEmpty
                                      ? report.locationName
                                      : report.category,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: color.withAlpha(30),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  _statusLabel(report),
                                  style: TextStyle(
                                    color: color,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            report.category,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(report.description),
                          if (report.adminNote != null &&
                              report.adminNote!.trim().isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceTint,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Catatan ULD:',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                      color: AppColors.primaryDark,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(report.adminNote!),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}

