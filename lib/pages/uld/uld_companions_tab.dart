import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../controllers/uld_controller.dart';
import '../../core/widgets/error_banner.dart';
import '../../models/companion_request.dart';
import '../../models/user_account.dart';

class UldCompanionsTab extends StatefulWidget {
  const UldCompanionsTab({super.key});

  @override
  State<UldCompanionsTab> createState() => _UldCompanionsTabState();
}

class _UldCompanionsTabState extends State<UldCompanionsTab> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<UldController>(
      builder: (context, controller, child) {
        if (controller.companionsStatus == UldLoadStatus.loading &&
            controller.companions.isEmpty &&
            controller.companionRequests.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.companionsStatus == UldLoadStatus.error) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ErrorBanner(message: controller.errorMessage ?? 'Gagal memuat data pendamping'),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => controller.loadCompanions(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () => controller.loadCompanions(),
          child: Column(
            children: [
              TabBar(
                controller: _tabController,
                labelColor: Theme.of(context).primaryColor,
                unselectedLabelColor: Colors.grey,
                indicatorColor: Theme.of(context).primaryColor,
                tabs: [
                  Tab(
                    icon: const Icon(Icons.volunteer_activism),
                    text: 'Pendamping (${controller.companions.length})',
                  ),
                  Tab(
                    icon: const Icon(Icons.assignment),
                    text: 'Permintaan (${controller.companionRequests.length})',
                  ),
                ],
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildCompanionsList(controller.companions),
                    _buildRequestsList(controller.companionRequests),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCompanionsList(List<UserAccount> companions) {
    if (companions.isEmpty) {
      return const Center(
        child: Text('Belum ada pendamping terdaftar.'),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: companions.length,
      itemBuilder: (context, index) {
        final comp = companions[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.green.shade100,
              child: const Icon(Icons.person, color: Colors.green),
            ),
            title: Text(comp.fullName, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(comp.email),
                if (comp.hasPhone) Text('HP: ${comp.phone}'),
              ],
            ),
            trailing: const Chip(
              label: Text('Aktif', style: TextStyle(color: Colors.white, fontSize: 12)),
              backgroundColor: Colors.green,
            ),
          ),
        );
      },
    );
  }

  Widget _buildRequestsList(List<CompanionRequest> requests) {
    if (requests.isEmpty) {
      return const Center(
        child: Text('Belum ada permintaan pendampingan.'),
      );
    }
    return Consumer<UldController>(
      builder: (context, controller, child) {
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: requests.length,
          itemBuilder: (context, index) {
            final req = requests[index];
            Color statusColor = Colors.grey;
            if (req.isMenunggu) statusColor = Colors.orange;
            if (req.isDicocokkan) statusColor = Colors.blue;
            if (req.isSelesai) statusColor = Colors.green;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                onTap: () => _showRequestDetailModal(context, controller, req),
                leading: Icon(Icons.assignment_ind, color: statusColor, size: 32),
                title: Text('Kebutuhan: ${req.needs}', style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text('Jadwal: ${req.schedule}'),
                    Text('ID Mahasiswa: ${req.studentUid}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
                trailing: Chip(
                  label: Text(
                    req.status.toUpperCase(),
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                  backgroundColor: statusColor,
                ),
              ),
            );
          },
        );
      },
    );
  }
  void _showRequestDetailModal(
      BuildContext context, UldController controller, CompanionRequest req) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Detail Permintaan',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop()),
                ],
              ),
              const Divider(),
              Text('Kebutuhan: ${req.needs}',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('Jadwal: ${req.schedule}'),
              const SizedBox(height: 12),
              if (req.isMenunggu) ...[
                const Text('Pilih Pendamping:',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                SizedBox(
                  height: 180,
                  child: controller.companions.isEmpty
                      ? const Center(
                          child: Text('Tidak ada pendamping terdaftar.'))
                      : ListView.builder(
                          itemCount: controller.companions.length,
                          itemBuilder: (context, idx) {
                            final comp = controller.companions[idx];
                            return ListTile(
                              leading: const CircleAvatar(
                                  child: Icon(Icons.person)),
                              title: Text(comp.fullName),
                              subtitle: Text(comp.email),
                              trailing: ElevatedButton(
                                onPressed: () async {
                                  await controller.assignCompanion(
                                    requestId: req.id,
                                    companionUid: comp.uid,
                                  );
                                  if (context.mounted) {
                                    Navigator.of(context).pop();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                          content: Text(
                                              'Pendamping ${comp.fullName} ditugaskan')),
                                    );
                                  }
                                },
                                child: const Text('Tugaskan'),
                              ),
                            );
                          },
                        ),
                ),
              ] else if (req.isDicocokkan) ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white),
                    onPressed: () async {
                      await controller.completeCompanionRequest(req.id);
                      if (context.mounted) {
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Permintaan selesai.')),
                        );
                      }
                    },
                    icon: const Icon(Icons.check),
                    label: const Text('Tandai Selesai'),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

}
