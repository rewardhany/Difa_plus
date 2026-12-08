import 'package:flutter/foundation.dart';
import '../models/app_notification.dart';
import '../models/campus_report.dart';
import '../models/companion_request.dart';
import '../models/disability_profile.dart';
import '../models/user_account.dart';

/// Mengumpulkan notifikasi in-app berdasarkan status nyata dari:
/// - UC-04: Kelengkapan profil & pengaturan disabilitas
/// - UC-10: Tindak lanjut laporan kendala fasilitas kampus
/// - UC-13 & UC-14: Status pengajuan & pencocokan pendamping
class NotificationController extends ChangeNotifier {
  final Set<String> _readIds = <String>{};
  List<AppNotification> _notifications = const [];

  List<AppNotification> get notifications => _notifications;

  int get unreadCount =>
      _notifications.where((item) => item.isUnread).length;

  /// Menyinkronkan daftar notifikasi dari state terbaru controller lain.
  void syncFromAppState({
    required UserAccount? account,
    required bool hasPassword,
    required DisabilityProfile? disabilityProfile,
    required List<CompanionRequest> companionRequests,
    required List<CampusReport> reports,
  }) {
    final generated = <AppNotification>[];

    // 1. Notifikasi dari UC-13 & UC-14 (Pendampingan)
    for (final req in companionRequests) {
      final statusLower = req.status.trim().toLowerCase();
      final notifId = 'companion_${req.id}_$statusLower';

      String title;
      String body;
      if (statusLower == 'dicocokkan') {
        title = 'Pendamping Berhasil Dicocokkan';
        body =
            'Pengajuan "${req.needs}" (${req.schedule}) telah dipasangkan dengan relawan pendamping.';
      } else if (statusLower == 'selesai') {
        title = 'Sesi Pendampingan Selesai';
        body =
            'Pendampingan "${req.needs}" pada ${req.schedule} telah ditandai selesai.';
      } else {
        title = 'Pengajuan Pendamping Menunggu';
        body =
            'Permintaan "${req.needs}" (${req.schedule}) sedang menunggu relawan yang tersedia.';
      }

      generated.add(
        AppNotification(
          id: notifId,
          type: AppNotificationType.companion,
          title: title,
          body: body,
          timestamp: req.createdAt,
          routeName: '/companions',
          isUnread: !_readIds.contains(notifId),
        ),
      );
    }

    // 2. Notifikasi dari UC-10 (Laporan Kendala Fasilitas)
    for (final rep in reports) {
      final statusLower = rep.status.trim().toLowerCase();
      final notifId = 'report_${rep.id}_$statusLower';

      String title;
      String body;
      if (statusLower == 'selesai' || statusLower == 'ditangani') {
        title = 'Laporan Fasilitas Telah Ditangani';
        body =
            'Kendala "${rep.category}" di ${rep.locationName} telah selesai ditindaklanjuti oleh ULD.';
      } else if (statusLower == 'diproses' || statusLower == 'proses') {
        title = 'Laporan Sedang Diproses ULD';
        body =
            'Tim ULD sedang menindaklanjuti laporan "${rep.category}" di ${rep.locationName}.';
      } else {
        title = 'Laporan Kendala Diterima';
        body =
            'Laporan "${rep.category}" di ${rep.locationName} tercatat dan diteruskan ke ULD.';
      }

      generated.add(
        AppNotification(
          id: notifId,
          type: AppNotificationType.report,
          title: title,
          body: body,
          timestamp: rep.createdAt,
          routeName: '/reports',
          isUnread: !_readIds.contains(notifId),
        ),
      );
    }

    // 3. Notifikasi dari UC-04 (Kelengkapan Profil & Mode Aksesibilitas)
    if (account != null) {
      final isMahasiswa = account.role == UserRole.mahasiswa;
      final missing = <String>[];
      if (!account.hasPhone) missing.add('nomor telepon');
      if (!hasPassword) missing.add('password akun');

      if (missing.isNotEmpty) {
        const id = 'profile_incomplete_account';
        generated.add(
          AppNotification(
            id: id,
            type: AppNotificationType.profile,
            title: 'Lengkapi Data Akun Kamu',
            body:
                'Tambahkan ${missing.join(' dan ')} agar koordinasi pendampingan dan login lebih mudah.',
            timestamp: DateTime.now().subtract(const Duration(minutes: 5)),
            routeName: '/complete-profile',
            isUnread: !_readIds.contains(id),
          ),
        );
      }

      if (isMahasiswa && (disabilityProfile?.isEmpty ?? true)) {
        const id = 'profile_incomplete_disability';
        generated.add(
          AppNotification(
            id: id,
            type: AppNotificationType.profile,
            title: 'Atur Profil Disabilitas (UC-04)',
            body:
                'Pilih kategori kebutuhan aksesibilitas agar antarmuka Difa+ otomatis menyesuaikan tampilanmu.',
            timestamp: DateTime.now().subtract(const Duration(minutes: 3)),
            routeName: '/profile',
            isUnread: !_readIds.contains(id),
          ),
        );
      }
    }

    // Urutkan terbaru di atas
    generated.sort((a, b) => b.timestamp.compareTo(a.timestamp));

    // Hindari notifyListeners berulang jika tidak ada perubahan isi
    if (_isSameList(_notifications, generated)) return;
    _notifications = generated;
    notifyListeners();
  }

  bool _isSameList(List<AppNotification> a, List<AppNotification> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id || a[i].isUnread != b[i].isUnread) {
        return false;
      }
    }
    return true;
  }

  void markAsRead(String id) {
    if (_readIds.contains(id)) return;
    _readIds.add(id);
    _notifications = _notifications
        .map((n) => n.id == id ? n.copyWith(isUnread: false) : n)
        .toList();
    notifyListeners();
  }

  void markAllAsRead() {
    if (unreadCount == 0) return;
    for (final n in _notifications) {
      _readIds.add(n.id);
    }
    _notifications =
        _notifications.map((n) => n.copyWith(isUnread: false)).toList();
    notifyListeners();
  }
}