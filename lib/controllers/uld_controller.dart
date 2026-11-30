import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../core/services/firebase_service.dart';
import '../models/campus_report.dart';
import '../models/companion_request.dart';
import '../models/user_account.dart';

enum UldLoadStatus { idle, loading, loaded, error }

class UldController extends ChangeNotifier {
  UldController({FirebaseService? firebaseService})
      : _firebaseOverride = firebaseService;

  final FirebaseService? _firebaseOverride;
  FirebaseService get _firebase => _firebaseOverride ?? FirebaseService.instance;

  UldLoadStatus overviewStatus = UldLoadStatus.idle;
  UldLoadStatus reportsStatus = UldLoadStatus.idle;
  UldLoadStatus companionsStatus = UldLoadStatus.idle;
  UldLoadStatus studentsStatus = UldLoadStatus.idle;

  String? errorMessage;

  int totalMahasiswa = 0;
  int totalPendamping = 0;
  int countNetra = 0;
  int countFisik = 0;
  int countLaporanBaru = 0;
  int countLaporanDiproses = 0;
  int countLaporanTerlambat = 0;
  int countPermintaanMenunggu = 0;

  List<CampusReport> reports = [];
  List<UserAccount> companions = [];
  List<CompanionRequest> companionRequests = [];
  List<UserAccount> students = [];
  UserAccount? selectedStudent;
  Map<String, dynamic>? selectedStudentProfile;
  bool isStudentDetailLoading = false;

  Future<void> loadOverview() async {
    overviewStatus = UldLoadStatus.loading;
    errorMessage = null;
    notifyListeners();

    try {
      final mSnap = await _firebase.usersCollection.where('role', isEqualTo: 'mahasiswa').count().get();
      totalMahasiswa = mSnap.count ?? 0;

      final pSnap = await _firebase.usersCollection.where('role', isEqualTo: 'pendamping').count().get();
      totalPendamping = pSnap.count ?? 0;

      final netraSnap = await _firebase.disabilityProfilesCollection.where('categories', arrayContains: 'netra').count().get();
      countNetra = netraSnap.count ?? 0;

      final fisikSnap = await _firebase.disabilityProfilesCollection.where('categories', arrayContains: 'fisik').count().get();
      countFisik = fisikSnap.count ?? 0;

      final reportsSnap = await _firebase.firestore.collection('campus_reports').orderBy('createdAt', descending: true).limit(100).get();

      final now = DateTime.now();
      countLaporanBaru = 0;
      countLaporanDiproses = 0;
      countLaporanTerlambat = 0;

      for (var doc in reportsSnap.docs) {
        final report = CampusReport.fromMap(doc.id, doc.data());
        if (report.isBaru) countLaporanBaru++;
        if (report.isDiproses) countLaporanDiproses++;
        if (report.isOverdue(now)) countLaporanTerlambat++;
      }

      final reqSnap = await _firebase.firestore.collection('companion_requests').where('status', isEqualTo: 'menunggu').count().get();
      countPermintaanMenunggu = reqSnap.count ?? 0;

      overviewStatus = UldLoadStatus.loaded;
    } catch (e) {
      overviewStatus = UldLoadStatus.error;
      errorMessage = 'Gagal memuat ringkasan ULD: $e';
    }
    notifyListeners();
  }

  Future<void> loadReports({int limit = 50}) async {
    reportsStatus = UldLoadStatus.loading;
    errorMessage = null;
    notifyListeners();

    try {
      final snap = await _firebase.firestore.collection('campus_reports').orderBy('createdAt', descending: true).limit(limit).get();
      reports = snap.docs.map((doc) => CampusReport.fromMap(doc.id, doc.data())).toList();
      reportsStatus = UldLoadStatus.loaded;
    } catch (e) {
      reportsStatus = UldLoadStatus.error;
      errorMessage = 'Gagal memuat daftar laporan: $e';
    }
    notifyListeners();
  }

  Future<void> loadCompanions() async {
    companionsStatus = UldLoadStatus.loading;
    errorMessage = null;
    notifyListeners();

    try {
      final compSnap = await _firebase.usersCollection.where('role', isEqualTo: 'pendamping').limit(50).get();
      companions = compSnap.docs.map((doc) => UserAccount.fromMap(doc.id, doc.data())).toList();

      final reqSnap = await _firebase.firestore.collection('companion_requests').orderBy('createdAt', descending: true).limit(50).get();
      companionRequests = reqSnap.docs.map((doc) => CompanionRequest.fromMap(doc.id, doc.data())).toList();

      companionsStatus = UldLoadStatus.loaded;
    } catch (e) {
      companionsStatus = UldLoadStatus.error;
      errorMessage = 'Gagal memuat data pendamping: $e';
    }
    notifyListeners();
  }

  Future<void> loadStudents({String? query}) async {
    studentsStatus = UldLoadStatus.loading;
    errorMessage = null;
    notifyListeners();

    try {
      final snap = await _firebase.usersCollection.where('role', isEqualTo: 'mahasiswa').limit(50).get();
      var list = snap.docs.map((doc) => UserAccount.fromMap(doc.id, doc.data())).toList();

      if (query != null && query.trim().isNotEmpty) {
        final q = query.trim().toLowerCase();
        list = list.where((u) => u.fullName.toLowerCase().contains(q) || u.email.toLowerCase().contains(q)).toList();
      }

      students = list;
      studentsStatus = UldLoadStatus.loaded;
    } catch (e) {
      studentsStatus = UldLoadStatus.error;
      errorMessage = 'Gagal memuat daftar mahasiswa: $e';
    }
    notifyListeners();
  }

  Future<void> loadStudentProfile(UserAccount student) async {
    selectedStudent = student;
    selectedStudentProfile = null;
    isStudentDetailLoading = true;
    notifyListeners();

    try {
      final profileDoc = await _firebase.disabilityProfilesCollection.doc(student.uid).get();
      if (profileDoc.exists) {
        selectedStudentProfile = profileDoc.data();
      } else {
        selectedStudentProfile = {'categories': []};
      }
    } catch (e) {
      selectedStudentProfile = {'error': e.toString()};
    } finally {
      isStudentDetailLoading = false;
      notifyListeners();
    }
  }

  void clearSelectedStudent() {
    selectedStudent = null;
    selectedStudentProfile = null;
    notifyListeners();
  }

  Future<void> assignCompanion({
    required String requestId,
    required String companionUid,
  }) async {
    companionsStatus = UldLoadStatus.loading;
    errorMessage = null;
    notifyListeners();

    try {
      await _firebase.firestore
          .collection('companion_requests')
          .doc(requestId)
          .update({
        'companionUid': companionUid,
        'status': 'dicocokkan',
      });

      await loadCompanions();
      await loadOverview();
    } catch (e) {
      companionsStatus = UldLoadStatus.error;
      errorMessage = 'Gagal menugaskan pendamping: $e';
      notifyListeners();
    }
  }

  Future<void> completeCompanionRequest(String requestId) async {
    companionsStatus = UldLoadStatus.loading;
    errorMessage = null;
    notifyListeners();

    try {
      await _firebase.firestore
          .collection('companion_requests')
          .doc(requestId)
          .update({
        'status': 'selesai',
      });

      await loadCompanions();
      await loadOverview();
    } catch (e) {
      companionsStatus = UldLoadStatus.error;
      errorMessage = 'Gagal menyelesaikan permintaan pendampingan: $e';
      notifyListeners();
    }
  }

  Future<void> updateReportStatus({
    required String reportId,
    required String newStatus,
    required String adminUid,
    String? adminNote,
  }) async {
    reportsStatus = UldLoadStatus.loading;
    errorMessage = null;
    notifyListeners();

    try {
      final updateData = <String, dynamic>{
        'status': newStatus,
        'updatedAt': Timestamp.now(),
        'handledBy': adminUid,
        if (newStatus == 'selesai') 'resolvedAt': Timestamp.now(),
        if (adminNote != null && adminNote.trim().isNotEmpty)
          'adminNote': adminNote.trim(),
      };

      await _firebase.firestore
          .collection('campus_reports')
          .doc(reportId)
          .update(updateData);

      await loadReports();
      await loadOverview();
    } catch (e) {
      reportsStatus = UldLoadStatus.error;
      errorMessage = 'Gagal memperbarui status laporan: $e';
      notifyListeners();
    }
  }
}
