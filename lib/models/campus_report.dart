import 'package:cloud_firestore/cloud_firestore.dart';

class CampusReport {
  final String id;
  final String reporterUid;
  final String category;
  final String locationName;
  final String description;
  final String status; // 'baru' | 'diproses' | 'selesai'
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? handledBy;
  final DateTime? resolvedAt;
  final String? adminNote;

  const CampusReport({
    required this.id,
    required this.reporterUid,
    required this.category,
    required this.locationName,
    required this.description,
    required this.status,
    required this.createdAt,
    this.updatedAt,
    this.handledBy,
    this.resolvedAt,
    this.adminNote,
  });

  bool get isSelesai => status == 'selesai';
  bool get isBaru => status == 'baru';
  bool get isDiproses => status == 'diproses';

  bool isOverdue(DateTime now) {
    if (isSelesai) return false;
    final diff = now.difference(createdAt);
    return diff.inHours >= 72;
  }

  factory CampusReport.fromMap(String id, Map<String, dynamic> map) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is DateTime) return val;
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    return CampusReport(
      id: id,
      reporterUid: map['reporterUid'] as String? ?? '',
      category: map['category'] as String? ?? 'Umum',
      locationName: map['locationName'] as String? ?? '',
      description: map['description'] as String? ?? '',
      status: map['status'] as String? ?? 'baru',
      createdAt: parseDate(map['createdAt']),
      updatedAt: map['updatedAt'] != null ? parseDate(map['updatedAt']) : null,
      handledBy: map['handledBy'] as String?,
      resolvedAt: map['resolvedAt'] != null ? parseDate(map['resolvedAt']) : null,
      adminNote: map['adminNote'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'reporterUid': reporterUid,
      'category': category,
      'locationName': locationName,
      'description': description,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      if (updatedAt != null) 'updatedAt': Timestamp.fromDate(updatedAt!),
      if (handledBy != null) 'handledBy': handledBy,
      if (resolvedAt != null) 'resolvedAt': Timestamp.fromDate(resolvedAt!),
      if (adminNote != null) 'adminNote': adminNote,
    };
  }
}

