import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app.dart';
// Dihasilkan otomatis oleh `flutterfire configure` — lihat catatan
// setup di README. Jangan commit file ini ke repo publik karena
// berisi konfigurasi project Firebase kalian.
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // App Check dibutuhkan Firebase AI Logic (Gemini).
  // Aktif untuk mode debug di Web (Chrome) maupun Android.
  if (kIsWeb && kDebugMode) {
    await FirebaseAppCheck.instance.activate(
      webProvider: ReCaptchaV3Provider('dummy-site-key'),
    );
  } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    await FirebaseAppCheck.instance.activate(
      androidProvider:
          kDebugMode ? AndroidProvider.debug : AndroidProvider.playIntegrity,
    );
  }

  runApp(const DifaPlusApp());
}