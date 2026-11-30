import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../controllers/accessibility_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../core/widgets/difa_logo.dart';
import '../../models/user_account.dart';

/// Mengecek apakah pengguna masih memiliki sesi aktif saat membuka aplikasi.
/// - Jika masih login (close app tanpa logout) -> langsung ke dashboard perannya.
/// - Jika sudah logout / pengguna baru -> diarahkan ke '/welcome'.
class AuthSplashPage extends StatefulWidget {
  const AuthSplashPage({super.key});

  @override
  State<AuthSplashPage> createState() => _AuthSplashPageState();
}

class _AuthSplashPageState extends State<AuthSplashPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkSession());
  }

  Future<void> _checkSession() async {
    final auth = context.read<AuthController>();
    final accessibility = context.read<AccessibilityController>();

    final restored = await auth.restoreActiveSession();
    if (!mounted) return;

    if (!restored || auth.currentAccount == null) {
      Navigator.of(context).pushReplacementNamed('/welcome');
      return;
    }

    final account = auth.currentAccount!;
    if (account.role == UserRole.uld) {
      Navigator.of(context).pushReplacementNamed('/uld');
      return;
    }

    await accessibility.loadAccessibilityProfile(account.uid);
    if (!mounted) return;

    if (account.role == UserRole.pendamping) {
      Navigator.of(context).pushReplacementNamed('/companion-home');
    } else {
      Navigator.of(context).pushReplacementNamed('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            DifaLogo(size: 64),
            SizedBox(height: 24),
            CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}