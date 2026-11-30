import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../controllers/auth_controller.dart';
import '../../core/services/remembered_account_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/auth_flow.dart';
import '../../core/widgets/accessible_button.dart';
import '../../core/widgets/accessible_text_field.dart';
import '../../core/widgets/centered_content.dart';
import '../../core/widgets/difa_logo.dart';
import '../../core/widgets/error_banner.dart';
import '../../core/widgets/social_button.dart';
import '../../core/widgets/user_avatar.dart';
import '../../models/user_account.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _rememberMe = true;
  bool _googleLoading = false;

  List<RememberedAccount> _savedAccounts = const [];
  bool _showManualForm = false;

  @override
  void initState() {
    super.initState();
    _loadSavedAccounts();
  }

  Future<void> _loadSavedAccounts() async {
    final list = await RememberedAccountService.loadAll();
    if (!mounted) return;
    setState(() {
      _savedAccounts = list;
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _notAvailable(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature belum tersedia.')),
    );
  }

  Future<void> _handleSavedAccountTap(RememberedAccount saved) async {
    if (saved.canAutoLogin) {
      final authController = context.read<AuthController>();
      final success = await authController.login(
        email: saved.email,
        password: saved.savedPassword!,
        rememberMe: true,
      );
      if (!success || !mounted) return;
      await goAfterAuth(context);
    } else {
      setState(() {
        _showManualForm = true;
        _emailController.text = saved.email;
        _passwordController.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masukkan kata sandi atau lanjutkan dengan Google.'),
        ),
      );
    }
  }

  Future<void> _removeSavedAccount(RememberedAccount saved) async {
    await RememberedAccountService.removeByUid(saved.uid);
    await _loadSavedAccounts();
  }

  Future<void> _handleLogin() async {
    final authController = context.read<AuthController>();
    final success = await authController.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
      rememberMe: _rememberMe,
    );
    if (!success || !mounted) return;
    await goAfterAuth(context);
  }

  Future<void> _handleGoogle() async {
    final auth = context.read<AuthController>();
    setState(() => _googleLoading = true);

    final result = await auth.signInWithGoogle();
    if (!mounted) return;
    setState(() => _googleLoading = false);

    switch (result) {
      case GoogleAuthResult.cancelled:
      case GoogleAuthResult.failed:
        return;
      case GoogleAuthResult.existingAccount:
        await goAfterAuth(context, viaGoogle: true);
        return;
      case GoogleAuthResult.newAccount:
        await goAfterAuth(context, viaGoogle: true, isNewAccount: true);
        return;
      case GoogleAuthResult.needsRole:
        final role = await askRole(context);
        if (!mounted) return;
        if (role == null) {
          await auth.logout();
          return;
        }
        final ok = await auth.finishGoogleSignUp(role);
        if (!ok || !mounted) return;
        await goAfterAuth(context, viaGoogle: true, isNewAccount: true);
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AuthController>();
    final textTheme = Theme.of(context).textTheme;
    final hasSaved = _savedAccounts.isNotEmpty && !_showManualForm;
    final isLoggingIn =
        controller.status == AuthStatus.loading && !_googleLoading;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Halaman Awal',
          onPressed: () {
            if (_showManualForm && _savedAccounts.isNotEmpty) {
              setState(() => _showManualForm = false);
            } else {
              Navigator.of(context).pushReplacementNamed('/welcome');
            }
          },
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: CenteredContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: DifaLogo(size: 52)),
                const SizedBox(height: 22),

                if (hasSaved) ...[
                  Text(
                    'Masuk Cepat',
                    textAlign: TextAlign.center,
                    style: textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Ketuk akun yang tersimpan di perangkat ini',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 20),

                  // Daftar Akun Bertumpuk ala Facebook / Instagram
                  Material(
                    color: Colors.white,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < _savedAccounts.length; i++) ...[
                          if (i > 0) const Divider(height: 1),
                          _SavedAccountRow(
                            account: _savedAccounts[i],
                            disabled: isLoggingIn || _googleLoading,
                            onTap: () =>
                                _handleSavedAccountTap(_savedAccounts[i]),
                            onRemove: () =>
                                _removeSavedAccount(_savedAccounts[i]),
                          ),
                        ],
                      ],
                    ),
                  ),

                  if (isLoggingIn) ...[
                    const SizedBox(height: 16),
                    const Center(child: CircularProgressIndicator()),
                  ],

                  if (controller.status == AuthStatus.error &&
                      controller.errorMessage != null) ...[
                    const SizedBox(height: 12),
                    ErrorBanner(message: controller.errorMessage!),
                  ],
                  const SizedBox(height: 18),
                  OutlinedButton.icon(
                    onPressed: () => setState(() {
                      _showManualForm = true;
                      _emailController.clear();
                      _passwordController.clear();
                    }),
                    icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
                    label: const Text('Masuk dengan akun lain'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Belum punya akun?'),
                      TextButton(
                        onPressed: () =>
                            Navigator.of(context).pushNamed('/register'),
                        child: const Text('Daftar'),
                      ),
                    ],
                  ),
                ] else ...[
                  Text(
                    'Selamat Datang Kembali',
                    textAlign: TextAlign.center,
                    style: textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Masuk untuk melanjutkan perjalananmu.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 24),
                  AccessibleTextField(
                    labelAbove: true,
                    label: 'Email',
                    hintText: 'Masukkan email kamu',
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon: Icons.mail_outline,
                  ),
                  const SizedBox(height: 16),
                  AccessibleTextField(
                    labelAbove: true,
                    label: 'Password',
                    hintText: 'Masukkan password',
                    controller: _passwordController,
                    obscureText: true,
                    prefixIcon: Icons.lock_outline,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Checkbox(
                        value: _rememberMe,
                        onChanged: (v) =>
                            setState(() => _rememberMe = v ?? false),
                      ),
                      const Text('Ingat saya'),
                      const Spacer(),
                      TextButton(
                        onPressed: () => _notAvailable('Reset password'),
                        child: const Text('Lupa password?'),
                      ),
                    ],
                  ),
                  if (controller.status == AuthStatus.error &&
                      controller.errorMessage != null) ...[
                    const SizedBox(height: 4),
                    ErrorBanner(message: controller.errorMessage!),
                    const SizedBox(height: 8),
                  ],
                  AccessibleButton(
                    label: 'Login',
                    isLoading: isLoggingIn,
                    onPressed: _googleLoading ? null : _handleLogin,
                  ),
                  const SizedBox(height: 20),
                  const Row(
                    children: [
                      Expanded(child: Divider()),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'atau',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                      Expanded(child: Divider()),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SocialButton(
                    label: 'Login dengan Google',
                    leading: const GoogleMark(),
                    isLoading: _googleLoading,
                    onPressed: _handleGoogle,
                  ),
                  const SizedBox(height: 12),
                  SocialButton(
                    label: 'Login dengan Apple',
                    leading: const Icon(Icons.apple, size: 22),
                    onPressed: () => _notAvailable('Login dengan Apple'),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Belum punya akun?'),
                      TextButton(
                        onPressed: () =>
                            Navigator.of(context).pushNamed('/register'),
                        child: const Text('Daftar'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SavedAccountRow extends StatelessWidget {
  final RememberedAccount account;
  final bool disabled;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  const _SavedAccountRow({
    required this.account,
    required this.disabled,
    required this.onTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final roleLabel = UserRoleX.fromString(account.role).label;
    final isPendamping = account.role == 'pendamping';

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      enabled: !disabled,
      onTap: onTap,
      leading: UserAvatar(
        fullName: account.fullName,
        avatarId: account.avatarId,
        photoBase64: account.photoBase64,
        radius: 26,
        fallbackColor:
            isPendamping ? const Color(0xFF0D9488) : AppColors.primary,
      ),
      title: Text(
        account.fullName,
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 2),
          Text(
            account.email,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: (isPendamping
                      ? const Color(0xFF0D9488)
                      : AppColors.primary)
                  .withAlpha(24),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              roleLabel,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isPendamping
                    ? const Color(0xFF0F766E)
                    : AppColors.primary,
              ),
            ),
          ),
        ],
      ),
      trailing: IconButton(
        icon: const Icon(Icons.close, size: 18, color: AppColors.textSecondary),
        tooltip: 'Hapus akun dari perangkat ini',
        onPressed: disabled ? null : onRemove,
      ),
    );
  }
}