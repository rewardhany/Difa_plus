import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:google_sign_in/google_sign_in.dart';
import '../core/services/firebase_service.dart';
import '../core/services/remembered_account_service.dart';
import '../models/disability_profile.dart';
import '../models/session_token.dart';
import '../models/user_account.dart';
import '../services_external/database_kampus_service.dart';

enum AuthStatus { idle, loading, authenticated, error }

enum GoogleAuthResult { existingAccount, newAccount, needsRole, cancelled, failed }

class AuthController extends ChangeNotifier {
  AuthController({
    FirebaseService? firebaseService,
    DatabaseKampusService? databaseKampusService,
  })  : _firebase = firebaseService ?? FirebaseService.instance,
        _databaseKampus = databaseKampusService ?? DatabaseKampusService();

  final FirebaseService _firebase;
  final DatabaseKampusService _databaseKampus;

  AuthStatus status = AuthStatus.idle;
  String? errorMessage;
  UserAccount? currentAccount;
  DisabilityProfile? currentDisabilityProfile;
  SessionToken? sessionToken;

  bool _isDemo = false;
  bool _demoHasPassword = true;
  bool get isDemo => _isDemo;

  bool get hasPassword {
    if (_isDemo) return _demoHasPassword;
    final user = _firebase.auth.currentUser;
    return user?.providerData.any((p) => p.providerId == 'password') ?? false;
  }

  bool get isGoogleAccount {
    if (_isDemo) return !_demoHasPassword;
    final user = _firebase.auth.currentUser;
    return user?.providerData.any((p) => p.providerId == 'google.com') ?? false;
  }

  Future<bool> restoreActiveSession() async {
    final user = _firebase.auth.currentUser;
    if (user == null) return false;

    try {
      final idToken = await user.getIdToken() ?? '';
      sessionToken = SessionToken.issue(uid: user.uid, idToken: idToken);

      final doc = await _firebase.usersCollection.doc(user.uid).get();
      if (!doc.exists) return false;

      currentAccount = UserAccount.fromMap(user.uid, doc.data()!);

      final profileDoc =
          await _firebase.disabilityProfilesCollection.doc(user.uid).get();
      if (profileDoc.exists) {
        currentDisabilityProfile =
            DisabilityProfile.fromMap(user.uid, profileDoc.data()!);
      } else {
        currentDisabilityProfile = DisabilityProfile.empty(user.uid);
      }

      status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  void setAuthenticatedSession(
    UserAccount account, {
    DisabilityProfile? profile,
    SessionToken? token,
  }) {
    currentAccount = account;
    currentDisabilityProfile = profile;
    sessionToken = token ?? SessionToken.issue(uid: account.uid, idToken: '');
    status = AuthStatus.authenticated;
    notifyListeners();
  }

  // ================================================== email + password

  Future<bool> login({
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    status = AuthStatus.loading;
    errorMessage = null;
    notifyListeners();

    try {
      final credential = await _firebase.auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = credential.user!;
      final idToken = await user.getIdToken() ?? '';
      sessionToken = SessionToken.issue(uid: user.uid, idToken: idToken);

      final doc = await _firebase.usersCollection.doc(user.uid).get();
      if (doc.exists) {
        currentAccount = UserAccount.fromMap(user.uid, doc.data()!);
      }

      final profileDoc =
          await _firebase.disabilityProfilesCollection.doc(user.uid).get();
      if (profileDoc.exists) {
        currentDisabilityProfile =
            DisabilityProfile.fromMap(user.uid, profileDoc.data()!);
      } else {
        currentDisabilityProfile = DisabilityProfile.empty(user.uid);
      }

      if (currentAccount != null) {
        if (rememberMe) {
          await RememberedAccountService.upsert(
            RememberedAccount(
              uid: currentAccount!.uid,
              email: currentAccount!.email,
              fullName: currentAccount!.fullName,
              role: currentAccount!.role.name,
              avatarId: currentAccount!.avatarId,
              photoBase64: currentAccount!.photoBase64,
              savedPassword: password,
            ),
          );
        } else {
          await RememberedAccountService.removeByUid(currentAccount!.uid);
        }
      }

      status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      status = AuthStatus.error;
      errorMessage = _mapFirebaseError(e);
      notifyListeners();
      return false;
    } catch (_) {
      status = AuthStatus.error;
      errorMessage = 'Login gagal. Silakan coba lagi.';
      notifyListeners();
      return false;
    }
  }

  // ================================================== Google

  Future<GoogleAuthResult> signInWithGoogle({
    UserRole? roleIfNew,
    List<DisabilityCategory> categoriesIfNew = const [],
  }) async {
    status = AuthStatus.loading;
    errorMessage = null;
    notifyListeners();

    try {
      final provider = GoogleAuthProvider()
        ..addScope('email')
        ..setCustomParameters({'prompt': 'select_account'});

      final UserCredential credential;
      if (kIsWeb) {
        credential = await _firebase.auth.signInWithPopup(provider);
      } else {
        final googleUser = await GoogleSignIn().signIn();
        if (googleUser == null) {
          status = AuthStatus.idle;
          notifyListeners();
          return GoogleAuthResult.cancelled;
        }
        final googleAuth = await googleUser.authentication;
        credential = await _firebase.auth.signInWithCredential(
          GoogleAuthProvider.credential(
            accessToken: googleAuth.accessToken,
            idToken: googleAuth.idToken,
          ),
        );
      }

      final user = credential.user!;
      final idToken = await user.getIdToken() ?? '';
      sessionToken = SessionToken.issue(uid: user.uid, idToken: idToken);

      final doc = await _firebase.usersCollection.doc(user.uid).get();
      if (doc.exists) {
        currentAccount = UserAccount.fromMap(user.uid, doc.data()!);
        final profileDoc =
            await _firebase.disabilityProfilesCollection.doc(user.uid).get();
        if (profileDoc.exists) {
          currentDisabilityProfile =
              DisabilityProfile.fromMap(user.uid, profileDoc.data()!);
        } else {
          currentDisabilityProfile = DisabilityProfile.empty(user.uid);
        }

        await RememberedAccountService.upsert(
          RememberedAccount(
            uid: currentAccount!.uid,
            email: currentAccount!.email,
            fullName: currentAccount!.fullName,
            role: currentAccount!.role.name,
            avatarId: currentAccount!.avatarId,
            photoBase64: currentAccount!.photoBase64,
          ),
        );

        status = AuthStatus.authenticated;
        notifyListeners();
        return GoogleAuthResult.existingAccount;
      }

      if (roleIfNew == null) {
        status = AuthStatus.idle;
        notifyListeners();
        return GoogleAuthResult.needsRole;
      }

      await _createGoogleAccount(user, roleIfNew, categories: categoriesIfNew);
      return GoogleAuthResult.newAccount;
    } on FirebaseAuthException catch (e) {
      if (_isCancelled(e)) {
        status = AuthStatus.idle;
        notifyListeners();
        return GoogleAuthResult.cancelled;
      }
      status = AuthStatus.error;
      errorMessage = _mapGoogleError(e);
      notifyListeners();
      return GoogleAuthResult.failed;
    } on PlatformException catch (e) {
      if (e.code == 'sign_in_canceled') {
        status = AuthStatus.idle;
        notifyListeners();
        return GoogleAuthResult.cancelled;
      }
      status = AuthStatus.error;
      errorMessage = e.code == 'network_error'
          ? 'Koneksi internet bermasalah. Periksa koneksi lalu coba lagi.'
          : 'Login Google gagal (${e.code}).';
      notifyListeners();
      return GoogleAuthResult.failed;
    } catch (_) {
      status = AuthStatus.error;
      errorMessage = 'Login dengan Google gagal. Silakan coba lagi.';
      notifyListeners();
      return GoogleAuthResult.failed;
    }
  }

  Future<bool> finishGoogleSignUp(
    UserRole role, {
    List<DisabilityCategory> categories = const [],
  }) async {
    final user = _firebase.auth.currentUser;
    if (user == null) {
      status = AuthStatus.error;
      errorMessage = 'Sesi Google berakhir. Silakan coba lagi.';
      notifyListeners();
      return false;
    }
    try {
      await _createGoogleAccount(user, role, categories: categories);
      return true;
    } catch (_) {
      status = AuthStatus.error;
      errorMessage = 'Gagal menyimpan data akun. Silakan coba lagi.';
      notifyListeners();
      return false;
    }
  }

  Future<void> _createGoogleAccount(
    User user,
    UserRole role, {
    List<DisabilityCategory> categories = const [],
  }) async {
    final displayName = user.displayName?.trim() ?? '';
    final account = UserAccount.create(
      uid: user.uid,
      email: user.email ?? '',
      fullName: displayName.isEmpty ? 'Pengguna' : displayName,
      role: role,
    );
    await _firebase.usersCollection.doc(user.uid).set(account.toMap());
    currentAccount = account;

    if (role == UserRole.mahasiswa) {
      final profile = DisabilityProfile(
        uid: user.uid,
        categories: categories,
        lastUpdated: DateTime.now(),
      );
      await _firebase.disabilityProfilesCollection
          .doc(user.uid)
          .set(profile.toMap());
      await _databaseKampus.saveDisabilityData(user.uid, profile.toMap());
      currentDisabilityProfile = profile;
    } else {
      currentDisabilityProfile = DisabilityProfile.empty(user.uid);
    }

    status = AuthStatus.authenticated;
    notifyListeners();
  }

  // ================================================== umum

  Future<void> refreshAccount() async {
    if (_isDemo) return;
    final uid = sessionToken?.uid ?? _firebase.currentUid;
    if (uid == null) return;
    try {
      await _firebase.auth.currentUser?.reload();
      final doc = await _firebase.usersCollection.doc(uid).get();
      if (doc.exists) {
        currentAccount = UserAccount.fromMap(uid, doc.data()!);
        final allSaved = await RememberedAccountService.loadAll();
        final match = allSaved.where((a) => a.uid == uid).firstOrNull;
        if (match != null) {
          await RememberedAccountService.upsert(
            RememberedAccount(
              uid: currentAccount!.uid,
              email: currentAccount!.email,
              fullName: currentAccount!.fullName,
              role: currentAccount!.role.name,
              avatarId: currentAccount!.avatarId,
              photoBase64: currentAccount!.photoBase64,
              savedPassword: match.savedPassword,
            ),
          );
        }
      }
      final profileDoc =
          await _firebase.disabilityProfilesCollection.doc(uid).get();
      if (profileDoc.exists) {
        currentDisabilityProfile =
            DisabilityProfile.fromMap(uid, profileDoc.data()!);
      } else {
        currentDisabilityProfile = DisabilityProfile.empty(uid);
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<void> logout() async {
    if (!kIsWeb) {
      try {
        await GoogleSignIn().signOut();
      } catch (_) {}
    }
    await _firebase.auth.signOut();
    currentAccount = null;
    currentDisabilityProfile = null;
    sessionToken = null;
    _isDemo = false;
    _demoHasPassword = true;
    status = AuthStatus.idle;
    errorMessage = null;
    notifyListeners();
  }

  // ================================================== mode demo

  void applyDemoAccount({
    required String name,
    required UserRole role,
    bool googleNew = false,
  }) {
    _isDemo = true;
    _demoHasPassword = !googleNew;
    currentAccount = UserAccount.create(
      uid: 'demo',
      email: 'demo@gmail.com',
      fullName: name,
      role: role,
    );
    sessionToken = SessionToken.issue(uid: 'demo', idToken: 'demo');
    status = AuthStatus.authenticated;
    notifyListeners();
  }

  void applyDemoUpdate({String? fullName, String? phone, bool? hasPassword}) {
    if (!_isDemo) return;
    currentAccount = currentAccount?.copyWith(fullName: fullName, phone: phone);
    if (hasPassword != null) _demoHasPassword = hasPassword;
    notifyListeners();
  }

  // ================================================== pesan error

  bool _isCancelled(FirebaseAuthException e) {
    const codes = {
      'popup-closed-by-user',
      'cancelled-popup-request',
      'web-context-canceled',
      'web-context-cancelled',
      'canceled',
      'user-cancelled',
    };
    return codes.contains(e.code);
  }

  String _mapGoogleError(FirebaseAuthException e) {
    switch (e.code) {
      case 'account-exists-with-different-credential':
        return 'Email ini sudah terdaftar dengan password. Masuk memakai email dan password.';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Periksa koneksi lalu coba lagi.';
      case 'operation-not-allowed':
        return 'Login Google belum diaktifkan di Firebase (Authentication > Sign-in method).';
      case 'popup-blocked':
        return 'Popup diblokir browser. Izinkan popup lalu coba lagi.';
      default:
        return 'Login dengan Google gagal: ${e.message ?? e.code}';
    }
  }

  String _mapFirebaseError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'Akun tidak ditemukan. Periksa email atau daftar akun baru.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi salah.';
      case 'invalid-email':
        return 'Format email tidak valid.';
      default:
        return 'Login gagal: ${e.message ?? e.code}';
    }
  }
}