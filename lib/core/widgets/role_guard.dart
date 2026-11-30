import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../controllers/auth_controller.dart';
import '../../models/user_account.dart';

/// RoleGuard: Memastikan hanya akun dengan peran yang diizinkan yang dapat mengakses widget/halaman.
/// Jika sesi kosong (sudah logout), arahkan ke '/welcome'.
/// Jika peran tidak sesuai, arahkan ke [redirectTo].
class RoleGuard extends StatelessWidget {
  final Set<UserRole> allowedRoles;
  final Widget child;
  final String redirectTo;

  const RoleGuard({
    super.key,
    required this.allowedRoles,
    required this.child,
    required this.redirectTo,
  });

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final account = auth.currentAccount;

    if (account == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          Navigator.of(context)
              .pushNamedAndRemoveUntil('/welcome', (route) => false);
        }
      });
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (!allowedRoles.contains(account.role)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          Navigator.of(context)
              .pushNamedAndRemoveUntil(redirectTo, (route) => false);
        }
      });
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return child;
  }
}