import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/uld_controller.dart';
import '../../core/widgets/error_banner.dart';
import '../../models/campus_report.dart';

class UldReportsTab extends StatefulWidget {
  final String? initialFilter;
  const UldReportsTab({super.key, this.initialFilter});

  @override
  State<UldReportsTab> createState() => _UldReportsTabState();
}

class _UldReportsTabState extends State<UldReportsTab> {
  String _filter = 'Semua';

  @override
  void initState() {
    super.initState();
    if (widget.initialFilter != null) _filter = widget.initialFilter!;
  }

  void _showDetailModal(BuildContext context, CampusReport r) {
    final noteController = TextEditingController(text: r.adminNote ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (modalContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(modalContext).viewInsets.bottom,
          left: 24, right: 24, top: 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Detail Laporan', style: Theme.of(context).textTheme.titleLarge),
              const Divider(),
              Text('Kategori: ${r.category}', style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('Lokasi: ${r.locationName}'),
              const SizedBox(height: 4),
              Text('Deskripsi: ${r.description}'),
              const SizedBox(height: 4),
              Text('Status: ${r.status}', style: TextStyle(color: r.isBaru ? Colors.orange : (r.isDiproses ? Colors.blue : Colors.green))),
              if (r.adminNote != null && r.adminNote!.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Catatan ULD:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueAccent)),
                      const SizedBox(height: 4),
                      Text(r.adminNote!),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              TextField(
                controller: noteController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Catatan Tindak Lanjut ULD',
                  hintText: 'Tuliskan catatan penanganan...',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (r.isBaru)
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                      icon: const Icon(Icons.hourglass_top),
                      label: const Text('Tandai Diproses'),
                      onPressed: () async {
                        final auth = context.read<AuthController>();
                        final adminUid = auth.sessionToken?.uid ?? auth.currentAccount?.uid ?? 'uld_admin';
                        final note = noteController.text;
                        await context.read<UldController>().updateReportStatus(
                          reportId: r.id,
                          newStatus: 'diproses',
                          adminUid: adminUid,
                          adminNote: note,
                        );
                        if (modalContext.mounted) {
                          Navigator.pop(modalContext);
                        }
                      },
                    ),
                  if (!r.isSelesai)
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                      icon: const Icon(Icons.check_circle),
                      label: const Text('Tandai Selesai'),
                      onPressed: () async {
                        final auth = context.read<AuthController>();
                        final adminUid = auth.sessionToken?.uid ?? auth.currentAccount?.uid ?? 'uld_admin';
                        final note = noteController.text;
                        await context.read<UldController>().updateReportStatus(
                          reportId: r.id,
                          newStatus: 'selesai',
                          adminUid: adminUid,
                          adminNote: note,
                        );
                        if (modalContext.mounted) {
                          Navigator.pop(modalContext);
                        }
                      },
                    ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, foregroundColor: Colors.white),
                    icon: const Icon(Icons.save),
                    label: const Text('Simpan Catatan'),
                    onPressed: () async {
                      final auth = context.read<AuthController>();
                      final adminUid = auth.sessionToken?.uid ?? auth.currentAccount?.uid ?? 'uld_admin';
                      final note = noteController.text;
                      await context.read<UldController>().updateReportStatus(
                        reportId: r.id,
                        newStatus: r.status,
                        adminUid: adminUid,
                        adminNote: note,
                      );
                      if (modalContext.mounted) {
                        Navigator.pop(modalContext);
                      }
                    },
                  ),
                  OutlinedButton(
                    onPressed: () => Navigator.pop(modalContext),
                    child: const Text('Tutup'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    ).whenComplete(noteController.dispose);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<UldController>(
      builder: (context, controller, child) {
        if (controller.reportsStatus == UldLoadStatus.loading && controller.reports.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.reportsStatus == UldLoadStatus.error) {
          return Center(child: ErrorBanner(message: controller.errorMessage ?? 'Gagal'));
        }

        final now = DateTime.now();
        final filtered = controller.reports.where((r) {
          if (_filter == 'Semua') return true;
          if (_filter == 'Baru') return r.isBaru;
          if (_filter == 'Diproses') return r.isDiproses;
          if (_filter == 'Selesai') return r.isSelesai;
          if (_filter == 'Terlambat') return r.isOverdue(now);
          return true;
        }).toList();

        return RefreshIndicator(
          onRefresh: () => controller.loadReports(),
          child: Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: ['Semua', 'Baru', 'Diproses', 'Selesai', 'Terlambat'].map((f) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f),
                      selected: _filter == f,
                      onSelected: (s) { if (s) setState(() => _filter = f); },
                    ),
                  )).toList(),
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(child: Text('Tidak ada laporan.'))
                    : ListView.builder(
                        itemCount: filtered.length,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemBuilder: (context, index) {
                          final r = filtered[index];
                          final overdue = r.isOverdue(now);
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: overdue ? const BorderSide(color: Colors.red) : BorderSide.none,
                            ),
                            child: ListTile(
                              title: Text(r.locationName.isNotEmpty ? r.locationName : r.category, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(r.description, maxLines: 2, overflow: TextOverflow.ellipsis),
                                  const SizedBox(height: 6),
                                  Text('Status: ${r.status}', style: TextStyle(color: r.isBaru ? Colors.orange : (r.isDiproses ? Colors.blue : Colors.green))),
                                ],
                              ),
                              onTap: () => _showDetailModal(context, r),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
