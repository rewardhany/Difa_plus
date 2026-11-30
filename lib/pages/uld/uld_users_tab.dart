import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../controllers/uld_controller.dart';
import '../../core/widgets/error_banner.dart';
import '../../models/user_account.dart';

class UldUsersTab extends StatefulWidget {
  const UldUsersTab({super.key});

  @override
  State<UldUsersTab> createState() => _UldUsersTabState();
}

class _UldUsersTabState extends State<UldUsersTab> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showStudentDetail(BuildContext context, UserAccount student, UldController controller) {
    controller.loadStudentProfile(student);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Consumer<UldController>(
        builder: (context, ctrl, child) {
          final categories = (ctrl.selectedStudentProfile?['categories'] as List?)?.cast<String>() ?? [];
          return Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(student.fullName, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                Text(student.email, style: const TextStyle(color: Colors.grey)),
                const Divider(height: 24),
                if (ctrl.isStudentDetailLoading)
                  const Center(child: CircularProgressIndicator())
                else ...[
                  const Text('Profil Disabilitas', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (categories.isEmpty)
                    const Text('Belum ada profil disabilitas khusus.')
                  else
                    Wrap(
                      spacing: 8,
                      children: categories.map((cat) => Chip(label: Text(cat.toUpperCase()))).toList(),
                    ),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () {
                      ctrl.clearSelectedStudent();
                      Navigator.pop(context);
                    },
                    child: const Text('Tutup'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<UldController>(
      builder: (context, controller, child) {
        if (controller.studentsStatus == UldLoadStatus.loading && controller.students.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.studentsStatus == UldLoadStatus.error) {
          return Center(child: ErrorBanner(message: controller.errorMessage ?? 'Gagal memuat mahasiswa'));
        }

        return RefreshIndicator(
          onRefresh: () => controller.loadStudents(query: _searchController.text),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Cari mahasiswa...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onSubmitted: (q) => controller.loadStudents(query: q),
                ),
              ),
              Expanded(
                child: controller.students.isEmpty
                    ? const Center(child: Text('Mahasiswa tidak ditemukan.'))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: controller.students.length,
                        itemBuilder: (context, index) {
                          final student = controller.students[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              leading: const CircleAvatar(child: Icon(Icons.person)),
                              title: Text(student.fullName, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text(student.email),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => _showStudentDetail(context, student, controller),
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
