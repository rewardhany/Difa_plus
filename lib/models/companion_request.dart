import 'package:cloud_firestore/cloud_firestore.dart';

class CompanionRequest {
  final String id;
  final String studentUid;
  final String? companionUid;
  final String needs;
  final String schedule;
  final String status; // 'menunggu' | 'dicocokkan' | 'selesai' | 'dibatalkan'
  final DateTime createdAt;

  const CompanionRequest({
    required this.id,
    required this.studentUid,
    this.companionUid,
    required this.needs,
    required this.schedule,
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
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
