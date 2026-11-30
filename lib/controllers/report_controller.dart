import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../core/services/firebase_service.dart';
import '../models/campus_report.dart';

enum ReportLoadStatus { idle, loading, loaded, error }

class ReportController extends ChangeNotifier {
  ReportController({FirebaseService? firebaseService})
      : _firebaseOverride = firebaseService;

  final FirebaseService? _firebaseOverride;
  FirebaseService get _firebase => _firebaseOverride ?? FirebaseService.instance;

  ReportLoadStatus status = ReportLoadStatus.idle;
  List<CampusReport> myReports = [];
  String? errorMessage;

  Future<void> loadMyReports(String uid) async {
    if (uid.isEmpty) return;
    status = ReportLoadStatus.loading;
    errorMessage = null;
    notifyListeners();

    try {
      final snap = await _firebase.firestore
          .collection('campus_reports')
          .where('reporterUid', isEqualTo: uid)
          .get();

      final list = snap.docs
          .map((doc) => CampusReport.fromMap(doc.id, doc.data()))
          .toList();

      // Sort newest-first on the client side to avoid Firestore composite index errors
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      myReports = list;
      status = ReportLoadStatus.loaded;
    } catch (e) {
      status = ReportLoadStatus.error;
      errorMessage = 'Gagal memuat daftar laporan: $e';
    }
    notifyListeners();
  }

  Future<bool> submitReport({
    required String reporterUid,
    required String category,
    required String locationName,
    required String description,
  }) async {
    if (reporterUid.isEmpty || locationName.trim().isEmpty || description.trim().isEmpty) {
      errorMessage = 'Mohon lengkapi semua bidang laporan.';
      notifyListeners();
      return false;
    }

    status = ReportLoadStatus.loading;
    errorMessage = null;
    notifyListeners();

    try {
      final newReportMap = {
        'reporterUid': reporterUid,
        'category': category,
        'locationName': locationName.trim(),
        'description': description.trim(),
        'status': 'baru',
        'createdAt': Timestamp.now(),
      };

      await _firebase.firestore.collection('campus_reports').add(newReportMap);

      await loadMyReports(reporterUid);
      return true;
    } catch (e) {
      status = ReportLoadStatus.error;
      errorMessage = 'Gagal mengirim laporan: $e';
      notifyListeners();
      return false;
    }
  }
}
