import 'package:cloud_firestore/cloud_firestore.dart';

/// Entity Availability untuk UC-12 (Manage Availability) & UC-14 (Match Buddy).
class CompanionAvailability {
  final String id;
  final String companionUid;
  final String companionName;
  final String day; // 'Senin' .. 'Minggu'
  final String timeSlot; // '08:00 - 10:00', dst.
  final String supportedCategory; // 'Fisik' | 'Netra' | 'Rungu/Wicara' | 'Semua Kategori'
  final DateTime createdAt;

  const CompanionAvailability({
    required this.id,
    required this.companionUid,
    required this.companionName,
    required this.day,
    required this.timeSlot,
    required this.supportedCategory,
    required this.createdAt,
  });

  factory CompanionAvailability.fromMap(String id, Map<String, dynamic> map) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is DateTime) return val;
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    return CompanionAvailability(
      id: id,
      companionUid: map['companionUid'] as String? ?? '',
      companionName: map['companionName'] as String? ?? 'Relawan Pendamping',
      day: map['day'] as String? ?? '',
      timeSlot: map['timeSlot'] as String? ?? '',
      supportedCategory:
          map['supportedCategory'] as String? ?? 'Semua Kategori',
      createdAt: parseDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'companionUid': companionUid,
      'companionName': companionName,
      'day': day,
      'timeSlot': timeSlot,
      'supportedCategory': supportedCategory,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

class CompanionRequest {
  final String id;
  final String studentUid;
  final String? companionUid;
  final String needs;
  final String schedule;
  final String? day;
  final String? timeSlot;
  final String? neededCategory;
  final String status; // 'menunggu' | 'dicocokkan' | 'selesai' | 'dibatalkan'
  final DateTime createdAt;

  const CompanionRequest({
    required this.id,
    required this.studentUid,
    this.companionUid,
    required this.needs,
    required this.schedule,
    this.day,
    this.timeSlot,
    this.neededCategory,
    required this.status,
    required this.createdAt,
  });

  bool get isMenunggu => status == 'menunggu';
  bool get isDicocokkan => status == 'dicocokkan';
  bool get isSelesai => status == 'selesai';

  factory CompanionRequest.fromMap(String id, Map<String, dynamic> map) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is DateTime) return val;
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    return CompanionRequest(
      id: id,
      studentUid: map['studentUid'] as String? ?? '',
      companionUid: map['companionUid'] as String?,
      needs: map['needs'] as String? ?? '',
      schedule: map['schedule'] as String? ?? '',
      day: map['day'] as String?,
      timeSlot: map['timeSlot'] as String?,
      neededCategory: map['neededCategory'] as String?,
      status: map['status'] as String? ?? 'menunggu',
      createdAt: parseDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'studentUid': studentUid,
      if (companionUid != null) 'companionUid': companionUid,
      'needs': needs,
      'schedule': schedule,
      if (day != null) 'day': day,
      if (timeSlot != null) 'timeSlot': timeSlot,
      if (neededCategory != null) 'neededCategory': neededCategory,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}