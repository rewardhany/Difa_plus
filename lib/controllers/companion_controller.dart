import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../core/services/firebase_service.dart';
import '../models/companion_request.dart';

enum CompanionLoadStatus { idle, loading, loaded, error }

class CompanionController extends ChangeNotifier {
  CompanionController({FirebaseService? firebaseService})
      : _firebaseOverride = firebaseService;

  final FirebaseService? _firebaseOverride;
  FirebaseService get _firebase => _firebaseOverride ?? FirebaseService.instance;

  CompanionLoadStatus status = CompanionLoadStatus.idle;
  List<CompanionRequest> requests = [];
  List<CompanionRequest> openRequests = [];
  String? errorMessage;

  Future<void> loadStudentRequests(String studentUid) async {
    if (studentUid.trim().isEmpty) return;
    status = CompanionLoadStatus.loading;
    errorMessage = null;
    notifyListeners();

    try {
      final snap = await _firebase.firestore
          .collection('companion_requests')
          .where('studentUid', isEqualTo: studentUid)
          .get();

      final list = snap.docs
          .map((doc) => CompanionRequest.fromMap(doc.id, doc.data()))
          .toList();

      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      requests = list;
      status = CompanionLoadStatus.loaded;
    } catch (e) {
      status = CompanionLoadStatus.error;
      errorMessage = 'Gagal memuat permintaan pendampingan: $e';
    }
    notifyListeners();
  }

  Future<void> loadCompanionTasks(String companionUid) async {
    if (companionUid.trim().isEmpty) return;
    status = CompanionLoadStatus.loading;
    errorMessage = null;
    notifyListeners();

    try {
      // 1. Tugas yang sudah diambil / ditugaskan ke pendamping ini
      final mySnap = await _firebase.firestore
          .collection('companion_requests')
          .where('companionUid', isEqualTo: companionUid)
          .get();

      final myList = mySnap.docs
          .map((doc) => CompanionRequest.fromMap(doc.id, doc.data()))
          .toList();
      myList.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      // 2. Permintaan terbuka dari mahasiswa yang menunggu ACC pendamping
      final openSnap = await _firebase.firestore
          .collection('companion_requests')
          .where('status', isEqualTo: 'menunggu')
          .get();

      final openList = openSnap.docs
          .map((doc) => CompanionRequest.fromMap(doc.id, doc.data()))
          .where((r) => r.companionUid == null || r.companionUid!.isEmpty)
          .toList();
      openList.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      requests = myList;
      openRequests = openList;
      status = CompanionLoadStatus.loaded;
    } catch (e) {
      status = CompanionLoadStatus.error;
      errorMessage = 'Gagal memuat tugas pendampingan: $e';
    }
    notifyListeners();
  }

  /// Pendamping langsung menerima (ACC) permintaan mahasiswa yang berstatus 'menunggu'.
  Future<bool> acceptRequest({
    required String requestId,
    required String companionUid,
  }) async {
    if (requestId.trim().isEmpty || companionUid.trim().isEmpty) return false;

    status = CompanionLoadStatus.loading;
    errorMessage = null;
    notifyListeners();

    try {
      await _firebase.firestore
          .collection('companion_requests')
          .doc(requestId)
          .update({
        'companionUid': companionUid.trim(),
        'status': 'dicocokkan',
      });

      await loadCompanionTasks(companionUid);
      return true;
    } catch (e) {
      status = CompanionLoadStatus.error;
      errorMessage = 'Gagal menerima permintaan: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> submitRequest({
    required String studentUid,
    required String needs,
    required String schedule,
  }) async {
    if (studentUid.trim().isEmpty ||
        needs.trim().isEmpty ||
        schedule.trim().isEmpty) {
      errorMessage = 'Mohon lengkapi kebutuhan dan jadwal pendampingan.';
      notifyListeners();
      return false;
    }

    status = CompanionLoadStatus.loading;
    errorMessage = null;
    notifyListeners();

    try {
      final newMap = {
        'studentUid': studentUid.trim(),
        'needs': needs.trim(),
        'schedule': schedule.trim(),
        'status': 'menunggu',
        'createdAt': Timestamp.now(),
      };

      await _firebase.firestore.collection('companion_requests').add(newMap);

      await loadStudentRequests(studentUid);
      return true;
    } catch (e) {
      status = CompanionLoadStatus.error;
      errorMessage = 'Gagal mengirim pengajuan pendampingan: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> updateRequestStatus({
    required String requestId,
    required String newStatus,
    required String currentUid,
    required bool isCompanion,
  }) async {
    if (requestId.trim().isEmpty) return;

    status = CompanionLoadStatus.loading;
    errorMessage = null;
    notifyListeners();

    try {
      await _firebase.firestore
          .collection('companion_requests')
          .doc(requestId)
          .update({'status': newStatus});

      if (isCompanion) {
        await loadCompanionTasks(currentUid);
      } else {
        await loadStudentRequests(currentUid);
      }
    } catch (e) {
      status = CompanionLoadStatus.error;
      errorMessage = 'Gagal memperbarui status permintaan: $e';
      notifyListeners();
    }
  }
}