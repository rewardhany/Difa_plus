import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../controllers/uld_controller.dart';
import '../../core/widgets/error_banner.dart';

class UldOverviewTab extends StatelessWidget {
  final Function(int targetTab)? onNavigateTab;
  const UldOverviewTab({super.key, this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    return Consumer<UldController>(
      builder: (context, controller, child) {
        if (controller.overviewStatus == UldLoadStatus.loading &&
            controller.totalMahasiswa == 0) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.overviewStatus == UldLoadStatus.error) {
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ErrorBanner(message: controller.errorMessage ?? 'Terjadi kesalahan'),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => controller.loadOverview(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () => controller.loadOverview(),
          child: ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              Text(
                'Dashboard Ringkasan ULD',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Unit Layanan Disabilitas — Statistik & Pemantauan Kampus',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 16),

              GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.4,
                children: [
                  _StatCard(
                    title: 'Mahasiswa',
                    value: '${controller.totalMahasiswa}',
                    icon: Icons.school,
                    color: Colors.blue,
                    onTap: () => onNavigateTab?.call(3),
                  ),
                  _StatCard(
                    title: 'Pendamping',
                    value: '${controller.totalPendamping}',
                    icon: Icons.volunteer_activism,
                    color: Colors.green,
                    onTap: () => onNavigateTab?.call(2),
                  ),
                  _StatCard(
                    title: 'Laporan Baru',
                    value: '${controller.countLaporanBaru}',
                    icon: Icons.report_problem,
                    color: Colors.orange,
                    onTap: () => onNavigateTab?.call(1),
                  ),
                  _StatCard(
                    title: 'Terlambat (>3 Hari)',
                    value: '${controller.countLaporanTerlambat}',
                    icon: Icons.warning_amber,
                    color: controller.countLaporanTerlambat > 0 ? Colors.red : Colors.grey,
                    isHighlighted: controller.countLaporanTerlambat > 0,
                    onTap: () => onNavigateTab?.call(1),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: _SecondaryStatCard(
                      title: 'Laporan Diproses',
                      value: '${controller.countLaporanDiproses}',
                      icon: Icons.sync,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SecondaryStatCard(
                      title: 'Permintaan Menunggu',
                      value: '${controller.countPermintaanMenunggu}',
                      icon: Icons.hourglass_empty,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Sebaran Kategori Disabilitas',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Catatan: Mahasiswa dapat terdaftar di lebih dari satu kategori.',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      const Divider(height: 24),
                      _CategoryRow(
                        label: 'Netra',
                        count: controller.countNetra,
                        icon: Icons.visibility_off,
                        color: Colors.indigo,
                      ),
                      const SizedBox(height: 12),
                      _CategoryRow(
                        label: 'Fisik',
                        count: controller.countFisik,
                        icon: Icons.accessible,
                        color: Colors.teal,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final bool isHighlighted;
  final VoidCallback? onTap;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.isHighlighted = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$title: $value',
      button: true,
      child: Card(
        elevation: isHighlighted ? 4 : 1,
        color: isHighlighted ? Colors.red.shade50 : null,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: isHighlighted ? const BorderSide(color: Colors.red, width: 1.5) : BorderSide.none,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(icon, color: color, size: 24),
                    Text(
                      value,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isHighlighted ? Colors.red.shade900 : Colors.black87,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SecondaryStatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _SecondaryStatCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$title: $value',
      child: Card(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Row(
            children: [
              Icon(icon, color: Colors.blueGrey, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      title,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  final String label;
  final int count;
  final IconData icon;
  final Color color;

  const _CategoryRow({
    required this.label,
    required this.count,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.1),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            'Disabilitas $label',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
          ),
        ),
        Text(
          '$count Mahasiswa',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color),
        ),
      ],
    );
  }
}