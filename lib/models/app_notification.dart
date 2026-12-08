import 'package:flutter/material.dart';

enum AppNotificationType {
  companion,
  report,
  profile,
}

class AppNotification {
  final String id;
  final AppNotificationType type;
  final String title;
  final String body;
  final DateTime timestamp;
  final String routeName;
  final bool isUnread;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.timestamp,
    required this.routeName,
    this.isUnread = true,
  });

  AppNotification copyWith({bool? isUnread}) {
    return AppNotification(
      id: id,
      type: type,
      title: title,
      body: body,
      timestamp: timestamp,
      routeName: routeName,
      isUnread: isUnread ?? this.isUnread,
    );
  }

  IconData get icon {
    switch (type) {
      case AppNotificationType.companion:
        return Icons.volunteer_activism;
      case AppNotificationType.report:
        return Icons.feedback_outlined;
      case AppNotificationType.profile:
        return Icons.accessible_forward;
    }
  }

  Color get color {
    switch (type) {
      case AppNotificationType.companion:
        return const Color(0xFF0D9488);
      case AppNotificationType.report:
        return const Color(0xFFDB2777);
      case AppNotificationType.profile:
        return const Color(0xFFD97706);
    }
  }

  String get categoryLabel {
    switch (type) {
      case AppNotificationType.companion:
        return 'Pendampingan (UC-13/14)';
      case AppNotificationType.report:
        return 'Laporan Fasilitas (UC-10)';
      case AppNotificationType.profile:
        return 'Profil & Aksesibilitas (UC-04)';
    }
  }
}