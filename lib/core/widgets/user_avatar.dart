import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';

class AvatarPreset {
  final String id;
  final String label;
  final Color color;
  final IconData? icon;

  const AvatarPreset({
    required this.id,
    required this.label,
    required this.color,
    this.icon,
  });
}

class UserAvatar extends StatelessWidget {
  final String fullName;
  final String? avatarId;
  final String? photoBase64;
  final double radius;
  final Color fallbackColor;

  const UserAvatar({
    super.key,
    required this.fullName,
    this.avatarId,
    this.photoBase64,
    this.radius = 20,
    this.fallbackColor = const Color(0xFF1D4ED8),
  });

  static const List<AvatarPreset> presets = [
    AvatarPreset(id: 'default', label: 'Inisial', color: Color(0xFF1D4ED8)),
    AvatarPreset(id: 'teal', label: 'Toska', color: Color(0xFF0D9488)),
    AvatarPreset(id: 'purple', label: 'Ungu', color: Color(0xFF7C3AED)),
    AvatarPreset(id: 'orange', label: 'Oranye', color: Color(0xFFEA580C)),
    AvatarPreset(id: 'pink', label: 'Merah Muda', color: Color(0xFFDB2777)),
    AvatarPreset(
      id: 'star',
      label: 'Bintang',
      color: Color(0xFF0284C7),
      icon: Icons.star_rounded,
    ),
    AvatarPreset(
      id: 'heart',
      label: 'Peduli',
      color: Color(0xFF059669),
      icon: Icons.volunteer_activism_rounded,
    ),
    AvatarPreset(
      id: 'school',
      label: 'Kampus',
      color: Color(0xFF4F46E5),
      icon: Icons.school_rounded,
    ),
  ];

  static AvatarPreset resolve(String? id, Color fallback) {
    if (id == null || id.isEmpty || id == 'default') {
      return AvatarPreset(id: 'default', label: 'Inisial', color: fallback);
    }
    return presets.firstWhere(
      (p) => p.id == id,
      orElse: () => AvatarPreset(id: 'default', label: 'Inisial', color: fallback),
    );
  }

  Uint8List? _decodePhoto() {
    if (photoBase64 == null || photoBase64!.trim().isEmpty) return null;
    try {
      final raw = photoBase64!.contains(',')
          ? photoBase64!.split(',').last
          : photoBase64!;
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _decodePhoto();
    if (bytes != null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: fallbackColor.withAlpha(30),
        backgroundImage: MemoryImage(bytes),
      );
    }

    final preset = resolve(avatarId, fallbackColor);
    final trimmed = fullName.trim();
    final initial = trimmed.isEmpty ? '?' : trimmed[0].toUpperCase();

    return CircleAvatar(
      radius: radius,
      backgroundColor: preset.color,
      child: preset.icon != null
          ? Icon(preset.icon, color: Colors.white, size: radius * 1.05)
          : Text(
              initial,
              style: TextStyle(
                color: Colors.white,
                fontSize: radius * 0.85,
                fontWeight: FontWeight.w800,
              ),
            ),
    );
  }
}