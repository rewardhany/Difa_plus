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
  List<CompanionAvailability> myAvailabilities = [];
  List<CompanionAvailability> allAvailabilities = [];
  String? errorMessage;

  static const List<String> _dayOrder = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  int _dayRank(String day) {
    final idx = _dayOrder.indexOf(day);
    return idx == -1 ? 99 : idx;
  }

  (int, int)? _parseTimeRangeMinutes(String slot) {
    final matches = RegExp(r'(\d{1,2}):(\d{2})').allMatches(slot).toList();
    if (matches.length < 2) return null;
    final startH = int.tryParse(matches[0].group(1)!) ?? 0;
    final startM = int.tryParse(matches[0].group(2)!) ?? 0;
    final endH = int.tryParse(matches[1].group(1)!) ?? 0;
    final endM = int.tryParse(matches[1].group(2)!) ?? 0;
    return (startH * 60 + startM, endH * 60 + endM);
  }

  bool _isOverlapping(String slotA, String slotB) {
    final rangeA = _parseTimeRangeMinutes(slotA);
    final rangeB = _parseTimeRangeMinutes(slotB);
    if (rangeA == null || rangeB == null) {
      return slotA.trim().toLowerCase() == slotB.trim().toLowerCase();
    }
    return rangeA.$1 < rangeB.$2 && rangeB.$1 < rangeA.$2;
  }

  bool _isWithinAvailability(String availSlot, String reqSlot) {
    final avail = _parseTimeRangeMinutes(availSlot);
    final req = _parseTimeRangeMinutes(reqSlot);
    if (avail == null || req == null) {
      return availSlot.trim().toLowerCase() == reqSlot.trim().toLowerCase();
    }
    return req.$1 >= avail.$1 && req.$2 <= avail.$2;
  }

  /// Mengecek apakah seorang relawan sudah terpakai pada hari & rentang jam tertentu.
  bool _isCompanionBusy({
    required String companionUid,
    required List<CompanionRequest> activeRequests,
    String? day,
    String? timeSlot,
  }) {
    if (day == null || day.trim().isEmpty) return false;
    return activeRequests.any((req) {
      if (req.companionUid != companionUid) return false;
      if ((req.day ?? '').trim().toLowerCase() != day.trim().toLowerCase()) {
        return false;
      }
      if (timeSlot == null ||
          timeSlot.trim().isEmpty ||
          req.timeSlot == null ||
          req.timeSlot!.trim().isEmpty) {
        return true;
      }
      return _isOverlapping(req.timeSlot!, timeSlot);
    });
  }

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

      final availSnap = await _firebase.firestore
          .collection('companion_availabilities')
          .get();
      final availList = availSnap.docs
          .map((doc) => CompanionAvailability.fromMap(doc.id, doc.data()))
          .toList();
      availList.sort((a, b) {
        final d = _dayRank(a.day).compareTo(_dayRank(b.day));
        return d != 0 ? d : a.timeSlot.compareTo(b.timeSlot);
      });

      requests = list;
      allAvailabilities = availList;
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
      final mySnap = await _firebase.firestore
          .collection('companion_requests')
          .where('companionUid', isEqualTo: companionUid)
          .get();

      final myList = mySnap.docs
          .map((doc) => CompanionRequest.fromMap(doc.id, doc.data()))
          .toList();
      myList.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      final openSnap = await _firebase.firestore
          .collection('companion_requests')
          .where('status', isEqualTo: 'menunggu')
          .get();

      final openList = openSnap.docs
          .map((doc) => CompanionRequest.fromMap(doc.id, doc.data()))
          .where((r) => r.companionUid == null || r.companionUid!.isEmpty)
          .toList();
      openList.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      final availSnap = await _firebase.firestore
          .collection('companion_availabilities')
          .where('companionUid', isEqualTo: companionUid)
          .get();

      final availList = availSnap.docs
          .map((doc) => CompanionAvailability.fromMap(doc.id, doc.data()))
          .toList();
      availList.sort((a, b) {
        final d = _dayRank(a.day).compareTo(_dayRank(b.day));
        return d != 0 ? d : a.timeSlot.compareTo(b.timeSlot);
      });

      requests = myList;
      openRequests = openList;
      myAvailabilities = availList;
      status = CompanionLoadStatus.loaded;
    } catch (e) {
      status = CompanionLoadStatus.error;
      errorMessage = 'Gagal memuat data pendamping: $e';
    }
    notifyListeners();
  }

  /// UC-12: Menambahkan satu atau banyak hari jadwal ketersediaan sekaligus.
  Future<bool> addAvailabilities({
    required String companionUid,
    required String companionName,
    required List<String> days,
    required String timeSlot,
    required String supportedCategory,
  }) async {
    final cleanDays =
        days.map((d) => d.trim()).where((d) => d.isNotEmpty).toList();
    if (companionUid.trim().isEmpty ||
        cleanDays.isEmpty ||
        timeSlot.trim().isEmpty) {
      errorMessage = 'Minimal pilih 1 hari dan rentang jam ketersediaan.';
      notifyListeners();
      return false;
    }

    final parsed = _parseTimeRangeMinutes(timeSlot);
    if (parsed != null && parsed.$2 <= parsed.$1) {
      errorMessage = 'Jam selesai harus lebih akhir dari jam mulai.';
      notifyListeners();
      return false;
    }

    // Cek bentrok jadwal untuk setiap hari yang dicentang
    final conflictedDays = <String>[];
    for (final day in cleanDays) {
      final hasConflict = myAvailabilities.any(
        (a) =>
            a.day.toLowerCase() == day.toLowerCase() &&
            _isOverlapping(a.timeSlot, timeSlot),
      );
      if (hasConflict) {
        conflictedDays.add(day);
      }
    }

    if (conflictedDays.isNotEmpty) {
      errorMessage =
          'Jadwal bentrok pada hari ${conflictedDays.join(', ')}: rentang jam bertabrakan dengan jadwal yang sudah ada.';
      notifyListeners();
      return false;
    }

    status = CompanionLoadStatus.loading;
    errorMessage = null;
    notifyListeners();

    try {
      final batch = _firebase.firestore.batch();
      final col = _firebase.firestore.collection('companion_availabilities');
      final resolvedName = companionName.trim().isEmpty
          ? 'Relawan Pendamping'
          : companionName.trim();
      final resolvedCat = supportedCategory.trim().isEmpty
          ? 'Semua Kategori'
          : supportedCategory.trim();

      for (final day in cleanDays) {
        final item = CompanionAvailability(
          id: '',
          companionUid: companionUid.trim(),
          companionName: resolvedName,
          day: day,
          timeSlot: timeSlot.trim(),
          supportedCategory: resolvedCat,
          createdAt: DateTime.now(),
        );
        batch.set(col.doc(), item.toMap());
      }

      await batch.commit();
      await loadCompanionTasks(companionUid);
      return true;
    } catch (e) {
      status = CompanionLoadStatus.error;
      errorMessage = 'Gagal menyimpan jadwal ketersediaan: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> addAvailability({
    required String companionUid,
    required String companionName,
    required String day,
    required String timeSlot,
    required String supportedCategory,
  }) {
    return addAvailabilities(
      companionUid: companionUid,
      companionName: companionName,
      days: [day],
      timeSlot: timeSlot,
      supportedCategory: supportedCategory,
    );
  }

  Future<void> deleteAvailability({
    required String availabilityId,
    required String companionUid,
  }) async {
    if (availabilityId.trim().isEmpty) return;

    status = CompanionLoadStatus.loading;
    errorMessage = null;
    notifyListeners();

    try {
      await _firebase.firestore
          .collection('companion_availabilities')
          .doc(availabilityId)
          .delete();

      await loadCompanionTasks(companionUid);
    } catch (e) {
      status = CompanionLoadStatus.error;
      errorMessage = 'Gagal menghapus jadwal ketersediaan: $e';
      notifyListeners();
    }
  }

  /// Relawan mengambil permintaan terbuka secara manual (dengan cek bentrok jadwal).
  Future<bool> acceptRequest({
    required String requestId,
    required String companionUid,
  }) async {
    if (requestId.trim().isEmpty || companionUid.trim().isEmpty) return false;

    status = CompanionLoadStatus.loading;
    errorMessage = null;
    notifyListeners();

    try {
      final targetDoc = await _firebase.firestore
          .collection('companion_requests')
          .doc(requestId)
          .get();

      if (!targetDoc.exists || targetDoc.data() == null) {
        status = CompanionLoadStatus.error;
        errorMessage = 'Permintaan pendampingan tidak ditemukan.';
        notifyListeners();
        return false;
      }

      final targetReq =
          CompanionRequest.fromMap(targetDoc.id, targetDoc.data()!);

      if (targetReq.status != 'menunggu' ||
          (targetReq.companionUid != null &&
              targetReq.companionUid!.trim().isNotEmpty)) {
        status = CompanionLoadStatus.error;
        errorMessage = 'Permintaan ini sudah diambil oleh relawan lain.';
        await loadCompanionTasks(companionUid);
        return false;
      }

      final activeSnap = await _firebase.firestore
          .collection('companion_requests')
          .where('companionUid', isEqualTo: companionUid.trim())
          .where('status', isEqualTo: 'dicocokkan')
          .get();

      final myActive = activeSnap.docs
          .map((d) => CompanionRequest.fromMap(d.id, d.data()))
          .toList();

      if (_isCompanionBusy(
        companionUid: companionUid.trim(),
        activeRequests: myActive,
        day: targetReq.day,
        timeSlot: targetReq.timeSlot,
      )) {
        status = CompanionLoadStatus.error;
        errorMessage =
            'Tidak bisa mengambil tugas ini karena bentrok dengan tugas aktifmu di hari & jam yang sama.';
        notifyListeners();
        return false;
      }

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

  /// UC-13 Request Buddy + otomatis menjalankan UC-14 Match Buddy
  /// dengan anti-double booking, prioritas spesialisasi, dan pemerataan beban.
  Future<bool> submitRequest({
    required String studentUid,
    required String needs,
    required String schedule,
    String? day,
    String? timeSlot,
    String? neededCategory,
    String? preferredCompanionUid,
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
      String? matchedCompanionUid;
      if (day != null && day.isNotEmpty) {
        final availSnap = await _firebase.firestore
            .collection('companion_availabilities')
            .where('day', isEqualTo: day)
            .get();

        // Ambil seluruh tugas aktif ('dicocokkan') agar relawan yang sedang sibuk tidak double-booked
        final activeSnap = await _firebase.firestore
            .collection('companion_requests')
            .where('status', isEqualTo: 'dicocokkan')
            .get();

        final activeRequests = activeSnap.docs
            .map((d) => CompanionRequest.fromMap(d.id, d.data()))
            .toList();

        // Hitung total tugas aktif per relawan untuk pemerataan beban kerja
        final activeCountByUid = <String, int>{};
        for (final req in activeRequests) {
          final cUid = req.companionUid;
          if (cUid != null && cUid.isNotEmpty) {
            activeCountByUid[cUid] = (activeCountByUid[cUid] ?? 0) + 1;
          }
        }

        final candidates = <CompanionAvailability>[];
        for (final doc in availSnap.docs) {
          final avail = CompanionAvailability.fromMap(doc.id, doc.data());
          if (avail.companionUid == studentUid) continue;

          final slotMatch = timeSlot == null ||
              timeSlot.isEmpty ||
              _isWithinAvailability(avail.timeSlot, timeSlot);
          final catMatch = neededCategory == null ||
              neededCategory.isEmpty ||
              avail.supportedCategory == 'Semua Kategori' ||
              avail.supportedCategory.toLowerCase() ==
                  neededCategory.toLowerCase();

          if (!slotMatch || !catMatch) continue;

          final isBusy = _isCompanionBusy(
            companionUid: avail.companionUid,
            activeRequests: activeRequests,
            day: day,
            timeSlot: timeSlot,
          );

          if (!isBusy) {
            candidates.add(avail);
          }
        }

        if (candidates.isNotEmpty) {
          candidates.sort((a, b) {
            // 1. Jika mahasiswa mengetuk kartu relawan tertentu, dahulukan relawan tersebut
            if (preferredCompanionUid != null &&
                preferredCompanionUid.isNotEmpty) {
              final aPref = a.companionUid == preferredCompanionUid ? 0 : 1;
              final bPref = b.companionUid == preferredCompanionUid ? 0 : 1;
              if (aPref != bPref) return aPref.compareTo(bPref);
            }

            // 2. Dahulukan relawan dengan kategori disabilitas spesifik dibanding 'Semua Kategori'
            final aSpec = a.supportedCategory == 'Semua Kategori' ? 1 : 0;
            final bSpec = b.supportedCategory == 'Semua Kategori' ? 1 : 0;
            if (aSpec != bSpec) return aSpec.compareTo(bSpec);

            // 3. Pemerataan beban: pilih relawan dengan jumlah tugas aktif paling sedikit
            final aLoad = activeCountByUid[a.companionUid] ?? 0;
            final bLoad = activeCountByUid[b.companionUid] ?? 0;
            if (aLoad != bLoad) return aLoad.compareTo(bLoad);

            // 4. Tie-breaker: jadwal yang didaftarkan lebih awal
            return a.createdAt.compareTo(b.createdAt);
          });

          matchedCompanionUid = candidates.first.companionUid;
        }
      }

      final isMatched =
          matchedCompanionUid != null && matchedCompanionUid.isNotEmpty;

      final newMap = <String, dynamic>{
        'studentUid': studentUid.trim(),
        if (isMatched) 'companionUid': matchedCompanionUid,
        'needs': needs.trim(),
        'schedule': schedule.trim(),
        if (day != null && day.isNotEmpty) 'day': day,
        if (timeSlot != null && timeSlot.isNotEmpty) 'timeSlot': timeSlot,
        if (neededCategory != null && neededCategory.isNotEmpty)
          'neededCategory': neededCategory,
        'status': isMatched ? 'dicocokkan' : 'menunggu',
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