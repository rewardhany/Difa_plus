import 'package:flutter/material.dart';
import '../core/services/firebase_service.dart';
import '../core/theme/accessible_theme.dart';
import '../core/theme/app_theme.dart';
import '../models/disability_profile.dart';

enum AccessibilityLoadStatus { idle, loading, loaded, error }

/// Control: AccessibilityController
/// Merealisasikan UC-04 Load Accessibility Profile.
class AccessibilityController extends ChangeNotifier {
  AccessibilityController({FirebaseService? firebaseService})
      : _firebase = firebaseService ?? FirebaseService.instance;

  final FirebaseService _firebase;

  AccessibilityLoadStatus status = AccessibilityLoadStatus.idle;
  DisabilityProfile? profile;
  ThemeData currentTheme = AppTheme.base;

  bool get needsProfileSetup =>
      status == AccessibilityLoadStatus.loaded &&
      (profile == null || profile!.isEmpty);

  Future<void> loadAccessibilityProfile(String uid) async {
    status = AccessibilityLoadStatus.loading;
    notifyListeners();

    try {
      final doc = await _firebase.disabilityProfilesCollection.doc(uid).get();
      debugPrint('DEBUG FIRESTORE DOC (${doc.id}) exists=${doc.exists} data=${doc.data()}');

      if (doc.exists && doc.data() != null) {
        profile = DisabilityProfile.fromMap(uid, doc.data()!);
      } else {
        profile = DisabilityProfile.empty(uid);
      }

      currentTheme = AccessibleTheme.resolve(profile!.categories);
      status = AccessibilityLoadStatus.loaded;
      notifyListeners();
    } catch (e, stack) {
      debugPrint('ERROR LOAD PROFILE: $e\n$stack');
      profile = null;
      currentTheme = AppTheme.base;
      status = AccessibilityLoadStatus.error;
      notifyListeners();
    }
  }

  void applyDemoProfile(List<DisabilityCategory> categories) {
    profile = DisabilityProfile(
      uid: 'demo',
      categories: categories,
      lastUpdated: DateTime.now(),
    );
    currentTheme = AccessibleTheme.resolve(categories);
    status = AccessibilityLoadStatus.loaded;
    notifyListeners();
  }

  void reset() {
    profile = null;
    currentTheme = AppTheme.base;
    status = AccessibilityLoadStatus.idle;
    notifyListeners();
  }
}