import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../controllers/accessibility_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../models/user_account.dart';

String routeAfterLogin({
  required UserAccount? account,
  required bool viaGoogle,
  required bool isNewAccount,
  required bool needsProfileSetup,
}) {
  if (account == null) {
    return '/login';
  }
  if (account.role == UserRole.uld) {
    return '/uld';
  }
  if (isNewAccount) {
    return '/onboarding';
  }
  if (account.role == UserRole.pendamping) {
    return '/companion-home';
  }
  if (!viaGoogle && needsProfileSetup) {
    return '/profile';
  }
  return '/home';
}

Future<void> goAfterAuth(
  BuildContext context, {
  bool viaGoogle = false,
  bool isNewAccount = false,
}) async {
  final auth = context.read<AuthController>();
  final accessibility = context.read<AccessibilityController>();
  final uid = auth.sessionToken?.uid;
  if (uid == null) return;

  final account = auth.currentAccount;
  if (account == null) {
    await auth.logout();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Akun belum terdaftar di Difa+')),
    );
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
    return;
  }

  if (account.role == UserRole.uld) {
    if (!context.mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/uld', (route) => false);
    return;
  }

  await accessibility.loadAccessibilityProfile(uid);
  if (!context.mounted) return;

  final route = routeAfterLogin(
    account: account,
    viaGoogle: viaGoogle,
    isNewAccount: isNewAccount,
    needsProfileSetup: accessibility.needsProfileSetup,
  );

  if (!context.mounted) return;
  Navigator.of(context).pushNamedAndRemoveUntil(route, (route) => false);
}

Future<void> confirmAndLogout(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Row(
        children: [
          Icon(Icons.logout, color: Colors.red),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Keluar dari Akun?',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
          ),
        ],
      ),
      content: const Text(
        'Apakah Anda yakin ingin keluar dari akun Difa+ saat ini?',
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Tidak'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Ya, Keluar'),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  if (confirmed != true || !context.mounted) return;

  final auth = context.read<AuthController>();
  final accessibility = context.read<AccessibilityController>();
  Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
  await auth.logout();
  accessibility.reset();
}

Future<UserRole?> askRole(BuildContext context) {
  return showModalBottomSheet<UserRole>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ListTile(
            title: Text(
              'Kamu mendaftar sebagai?',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text('Akun Google ini belum terdaftar di Difa+.'),
          ),
          ListTile(
            leading: const Icon(Icons.school_outlined),
            title: const Text('Mahasiswa'),
            onTap: () => Navigator.pop(sheetContext, UserRole.mahasiswa),
          ),
          ListTile(
            leading: const Icon(Icons.volunteer_activism_outlined),
            title: const Text('Pendamping'),
            onTap: () => Navigator.pop(sheetContext, UserRole.pendamping),
          ),
        ],
      ),
    ),
  );
}