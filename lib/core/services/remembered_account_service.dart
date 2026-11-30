import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class RememberedAccount {
  final String uid;
  final String email;
  final String fullName;
  final String role;
  final String? avatarId;
  final String? photoBase64;
  final String? savedPassword;

  const RememberedAccount({
    required this.uid,
    required this.email,
    required this.fullName,
    required this.role,
    this.avatarId,
    this.photoBase64,
    this.savedPassword,
  });

  bool get canAutoLogin =>
      savedPassword != null && savedPassword!.trim().isNotEmpty;

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'email': email,
        'fullName': fullName,
        'role': role,
        'avatarId': avatarId,
        'photoBase64': photoBase64,
        'savedPassword': savedPassword,
      };

  factory RememberedAccount.fromJson(Map<String, dynamic> map) {
    return RememberedAccount(
      uid: map['uid'] as String? ?? '',
      email: map['email'] as String? ?? '',
      fullName: map['fullName'] as String? ?? '',
      role: map['role'] as String? ?? 'mahasiswa',
      avatarId: map['avatarId'] as String?,
      photoBase64: map['photoBase64'] as String?,
      savedPassword: map['savedPassword'] as String?,
    );
  }
}

class RememberedAccountService {
  static const _listKey = 'difa_plus_remembered_accounts_v2';
  static const _legacyKey = 'difa_plus_remembered_account_v1';

  static Future<List<RememberedAccount>> loadAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_legacyKey);
      final raw = prefs.getString(_listKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => RememberedAccount.fromJson(e as Map<String, dynamic>))
          .where((a) => a.email.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> upsert(RememberedAccount account) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = (await loadAll()).toList();
      list.removeWhere(
        (a) =>
            a.uid == account.uid ||
            a.email.toLowerCase() == account.email.toLowerCase(),
      );
      list.insert(0, account);
      await prefs.setString(
        _listKey,
        jsonEncode(list.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  static Future<void> removeByUid(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = (await loadAll()).toList();
      list.removeWhere((a) => a.uid == uid);
      await prefs.setString(
        _listKey,
        jsonEncode(list.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }
}