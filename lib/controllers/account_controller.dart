import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../core/services/firebase_service.dart';

enum AccountSaveStatus { idle, saving, success, error }

class AccountController extends ChangeNotifier {
  AccountController({FirebaseService? firebaseService})
      : _firebase = firebaseService ?? FirebaseService.instance;

  final FirebaseService _firebase;

  AccountSaveStatus status = AccountSaveStatus.idle;
  String? errorMessage;

  final Map<String, String> fieldErrors = {};
  bool detailsSaved = false;

  void reset() {
    status = AccountSaveStatus.idle;
    errorMessage = null;
    detailsSaved = false;
    fieldErrors.clear();
  }

  void clearFieldError(String key) {
    if (fieldErrors.remove(key) != null) notifyListeners();
  }

  bool validate({
    required String fullName,
    required String phone,
    String password = '',
    String confirm = '',
  }) {
    fieldErrors.clear();

    if (fullName.trim().isEmpty) {
      fieldErrors['name'] = 'Nama lengkap wajib diisi.';
    }

    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (phone.trim().isEmpty) {
      fieldErrors['phone'] = 'No. telepon wajib diisi.';
    } else if (digits.length < 8) {
      fieldErrors['phone'] = 'No. telepon tidak valid (minimal 8 angka).';
    }

    if (password.isNotEmpty || confirm.isNotEmpty) {
      if (password.isEmpty) {
        fieldErrors['password'] = 'Password wajib diisi.';
      } else if (password.length < 8) {
        fieldErrors['password'] = 'Password minimal 8 karakter.';
      }
      if (confirm.isEmpty) {
        fieldErrors['confirm'] = 'Konfirmasi password wajib diisi.';
      } else if (password != confirm) {
        fieldErrors['confirm'] = 'Konfirmasi password tidak sesuai.';
      }
    }

    notifyListeners();
    return fieldErrors.isEmpty;
  }

  Future<bool> save({
    required String uid,
    required String fullName,
    required String phone,
    String? avatarId,
    String? photoBase64,
    bool clearPhoto = false,
    String? major,
    String? cohort,
    String? bio,
    String newPassword = '',
  }) async {
    status = AccountSaveStatus.saving;
    errorMessage = null;
    detailsSaved = false;
    notifyListeners();

    try {
      final data = <String, dynamic>{
        'fullName': fullName.trim(),
        'phone': phone.trim(),
        'avatarId': (avatarId ?? 'default').trim(),
        'major': (major ?? '').trim(),
        'cohort': (cohort ?? '').trim(),
        'bio': (bio ?? '').trim(),
      };
      if (clearPhoto) {
        data['photoBase64'] = FieldValue.delete();
      } else if (photoBase64 != null && photoBase64.isNotEmpty) {
        data['photoBase64'] = photoBase64;
      }

      await _firebase.usersCollection.doc(uid).set(
            data,
            SetOptions(merge: true),
          );
      detailsSaved = true;

      if (newPassword.isNotEmpty) {
        final user = _firebase.auth.currentUser;
        final email = user?.email;
        if (user == null || email == null) {
          throw FirebaseAuthException(code: 'no-email');
        }
        await user.linkWithCredential(
          EmailAuthProvider.credential(email: email, password: newPassword),
        );
      }

      status = AccountSaveStatus.success;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      status = AccountSaveStatus.error;
      errorMessage = (detailsSaved
              ? 'Data profil tersimpan, tetapi password belum bisa diatur. '
              : '') +
          _mapError(e);
      notifyListeners();
      return false;
    } catch (_) {
      status = AccountSaveStatus.error;
      errorMessage = 'Gagal menyimpan profil. Silakan coba lagi.';
      notifyListeners();
      return false;
    }
  }

  String _mapError(FirebaseAuthException e) {
    switch (e.code) {
      case 'requires-recent-login':
        return 'Demi keamanan, keluar lalu masuk lagi dengan Google, kemudian atur password.';
      case 'provider-already-linked':
        return 'Akun ini sudah punya password.';
      case 'weak-password':
        return 'Password terlalu lemah.';
      case 'credential-already-in-use':
      case 'email-already-in-use':
        return 'Email ini sudah dipakai akun lain.';
      case 'no-email':
        return 'Akun ini tidak punya email.';
      default:
        return e.message ?? e.code;
    }
  }
}