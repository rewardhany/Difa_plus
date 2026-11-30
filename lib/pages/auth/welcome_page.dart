import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../controllers/accessibility_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/accessible_button.dart';
import '../../core/widgets/centered_content.dart';
import '../../core/widgets/difa_logo.dart';
import '../../core/widgets/scene_illustration.dart';
import '../../core/widgets/social_button.dart';
import '../../models/disability_profile.dart';
import '../../models/user_account.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  void _showInfoSheet(
    BuildContext context, {
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: AppColors.primary, size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(sheetContext),
                  ),
                ],
              ),
              const Divider(height: 20),
              ...children,
            ],
          ),
        ),
      ),
    );
  }

  void _openHelp(BuildContext context) {
    _showInfoSheet(
      context,
      icon: Icons.help_outline,
      title: 'Pusat Bantuan Difa+',
      children: const [
        Text(
          '• Mahasiswa Disabilitas: Daftar atau masuk menggunakan email kampus/pribadi untuk mengakses peta fasilitas ramah kursi roda, pengajuan pendamping, dan pelaporan kendala aksesibilitas.',
          style: TextStyle(height: 1.45),
        ),
        SizedBox(height: 10),
        Text(
          '• Relawan Pendamping: Masuk sebagai Pendamping untuk menerima (ACC) permintaan bantuan dari mahasiswa secara langsung.',
          style: TextStyle(height: 1.45),
        ),
        SizedBox(height: 10),
        Text(
          '• Lupa Kata Sandi atau Kendala Akun? Hubungi admin Unit Layanan Disabilitas (ULD) melalui menu Kontak.',
          style: TextStyle(height: 1.45),
        ),
      ],
    );
  }

  void _openContact(BuildContext context) {
    _showInfoSheet(
      context,
      icon: Icons.support_agent,
      title: 'Kontak Layanan ULD Kampus',
      children: const [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.mail_outline, color: AppColors.primary),
          title: Text('Email Resmi ULD'),
          subtitle: Text('uld@upi.edu'),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.phone_in_talk_outlined, color: AppColors.primary),
          title: Text('Hotline Layanan Disabilitas'),
          subtitle: Text('(022) 2013163 • Senin–Jumat, 08.00–16.00 WIB'),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.location_on_outlined, color: AppColors.primary),
          title: Text('Sekretariat ULD'),
          subtitle: Text('Gedung Pusat Layanan Mahasiswa Lt. 1, Kampus Bumi Siliwangi'),
        ),
      ],
    );
  }

  void _openAbout(BuildContext context) {
    _showInfoSheet(
      context,
      icon: Icons.info_outline,
      title: 'Tentang Difa+',
      children: const [
        Text(
          'Difa+ adalah platform ekosistem kampus inklusif yang menghubungkan mahasiswa penyandang disabilitas, relawan pendamping, dan Unit Layanan Disabilitas (ULD) dalam satu aplikasi terpadu.',
          style: TextStyle(height: 1.5),
        ),
        SizedBox(height: 12),
        Text(
          'Versi Aplikasi 1.0 • Universitas Pendidikan Indonesia',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Future<void> _openDemoSheet(BuildContext context) async {
    final accessibility = context.read<AccessibilityController>();
    final auth = context.read<AuthController>();
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Mode demo (hanya debug)',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text('Lihat tampilan tanpa login. Data tidak disimpan.'),
            ),
            ListTile(
              leading: const Icon(Icons.visibility_off),
              title: const Text('Netra'),
              onTap: () => Navigator.pop(sheetContext, 'netra'),
            ),
            ListTile(
              leading: const Icon(Icons.accessible),
              title: const Text('Fisik'),
              onTap: () => Navigator.pop(sheetContext, 'fisik'),
            ),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Tanpa kategori'),
              onTap: () => Navigator.pop(sheetContext, 'none'),
            ),
            const Divider(),
            ListTile(
              leading: const GoogleMark(),
              title: const Text('Akun Google baru'),
              subtitle: const Text('Onboarding lalu banner "Lengkapi profil"'),
              onTap: () => Navigator.pop(sheetContext, 'google'),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !context.mounted) return;

    if (choice == 'google') {
      auth.applyDemoAccount(
        name: 'Andi Pratama',
        role: UserRole.mahasiswa,
        googleNew: true,
      );
      accessibility.applyDemoProfile(const <DisabilityCategory>[]);
      Navigator.of(context).pushNamed('/onboarding');
      return;
    }

    final categories = switch (choice) {
      'netra' => <DisabilityCategory>[DisabilityCategory.netra],
      'fisik' => <DisabilityCategory>[DisabilityCategory.fisik],
      _ => <DisabilityCategory>[],
    };
    accessibility.applyDemoProfile(categories);
    Navigator.of(context).pushNamed('/home');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFDCEBFF), AppColors.background],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            child: CenteredContent(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: DifaLogo(size: 58)),
                  const SizedBox(height: 20),
                  Text(
                    'Akses lebih mudah,\nuntuk semua.',
                    textAlign: TextAlign.center,
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Temukan peta kampus aksesibel, pendamping kuliah, '
                    'dan layanan dukungan disabilitas dalam satu tempat.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const AspectRatio(
                    aspectRatio: 1.08,
                    child: SceneIllustration(variant: SceneVariant.welcome),
                  ),
                  const SizedBox(height: 16),
                  AccessibleButton(
                    label: 'Masuk',
                    onPressed: () =>
                        Navigator.of(context).pushNamed('/login'),
                  ),
                  const SizedBox(height: 10),
                  AccessibleButton(
                    label: 'Daftar Akun Baru',
                    outlined: true,
                    onPressed: () =>
                        Navigator.of(context).pushNamed('/register'),
                  ),
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      TextButton.icon(
                        onPressed: () => _openHelp(context),
                        icon: const Icon(Icons.help_outline, size: 18),
                        label: const Text('Bantuan'),
                      ),
                      TextButton.icon(
                        onPressed: () => _openContact(context),
                        icon: const Icon(Icons.support_agent, size: 18),
                        label: const Text('Kontak'),
                      ),
                      TextButton.icon(
                        onPressed: () => _openAbout(context),
                        icon: const Icon(Icons.info_outline, size: 18),
                        label: const Text('Tentang'),
                      ),
                    ],
                  ),
                  if (kDebugMode)
                    TextButton.icon(
                      onPressed: () => _openDemoSheet(context),
                      icon: const Icon(Icons.visibility_outlined, size: 18),
                      label: const Text('Lihat tampilan demo (debug)'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}