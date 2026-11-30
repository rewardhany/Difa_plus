import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/firebase_service.dart';
import '../theme/app_theme.dart';
import '../../models/companion_request.dart';
import '../../models/disability_profile.dart';
import '../../models/user_account.dart';
import 'user_avatar.dart';

Future<void> showStudentProfileSheet(
  BuildContext context, {
  required String studentUid,
  CompanionRequest? fallbackRequest,
}) async {
  await showUserProfileSheet(
    context,
    uid: studentUid,
    sheetTitle: 'Profil Mahasiswa',
    accentColor: AppColors.primary,
    fallbackRequest: fallbackRequest,
  );
}

Future<void> showUserProfileSheet(
  BuildContext context, {
  required String uid,
  String sheetTitle = 'Profil Pengguna',
  Color accentColor = AppColors.primary,
  CompanionRequest? fallbackRequest,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => _UserProfileSheetBody(
      uid: uid,
      sheetTitle: sheetTitle,
      accentColor: accentColor,
      fallbackRequest: fallbackRequest,
    ),
  );
}

class _UserProfileSheetBody extends StatelessWidget {
  final String uid;
  final String sheetTitle;
  final Color accentColor;
  final CompanionRequest? fallbackRequest;

  const _UserProfileSheetBody({
    required this.uid,
    required this.sheetTitle,
    required this.accentColor,
    this.fallbackRequest,
  });

  Future<(UserAccount?, DisabilityProfile?, String?)> _fetchUser() async {
    final cleanUid = uid.trim();
    final firebase = FirebaseService.instance;
    String? note;

    if (cleanUid.isNotEmpty) {
      try {
        final doc = await firebase.usersCollection.doc(cleanUid).get();
        if (doc.exists && doc.data() != null) {
          final account = UserAccount.fromMap(doc.id, doc.data()!);
          DisabilityProfile? disability;
          if (account.role == UserRole.mahasiswa) {
            try {
              final pDoc =
                  await firebase.disabilityProfilesCollection.doc(cleanUid).get();
              if (pDoc.exists && pDoc.data() != null) {
                disability = DisabilityProfile.fromMap(pDoc.id, pDoc.data()!);
              }
            } catch (_) {}
          }
          return (account, disability, null);
        }

        final query = await firebase.usersCollection
            .where('uid', isEqualTo: cleanUid)
            .limit(1)
            .get();
        if (query.docs.isNotEmpty) {
          final first = query.docs.first;
          final account = UserAccount.fromMap(first.id, first.data());
          return (account, null, null);
        }
      } catch (e) {
        note = 'Akses koleksi users terbatas (${e.toString()}).';
      }
    }

    return (null, null, note);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: FutureBuilder<(UserAccount?, DisabilityProfile?, String?)>(
          future: _fetchUser(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 220,
                child: Center(child: CircularProgressIndicator()),
              );
            }

            final account = snapshot.data?.$1;
            final disability = snapshot.data?.$2;
            final infoNote = snapshot.data?.$3;

            if (account == null) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Data profil tidak ditemukan.',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (infoNote != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      infoNote,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Tutup'),
                  ),
                ],
              );
            }

            final isMahasiswa = account.role == UserRole.mahasiswa;
            final categories =
                disability?.categories ?? const <DisabilityCategory>[];
            final categoryText = categories.isEmpty
                ? 'Belum diatur'
                : categories.map((c) => c.label).join(', ');

            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          sheetTitle,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        tooltip: 'Tutup profil',
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  UserAvatar(
                    fullName: account.fullName,
                    avatarId: account.avatarId,
                    photoBase64: account.photoBase64,
                    radius: 42,
                    fallbackColor: accentColor,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    account.fullName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${account.role.label} • ${account.email}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceTint,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        if (isMahasiswa) ...[
                          _DetailRow(
                            icon: Icons.accessible_forward,
                            label: 'Jenis Disabilitas',
                            value: categoryText,
                            iconColor: accentColor,
                          ),
                          const Divider(height: 18),
                        ],
                        _DetailRow(
                          icon: Icons.phone_outlined,
                          label: 'No. Telepon / WA',
                          value: account.hasPhone
                              ? account.phone!
                              : 'Belum diisi',
                          iconColor: accentColor,
                        ),
                        const Divider(height: 18),
                        _DetailRow(
                          icon: Icons.school_outlined,
                          label: 'Prodi / Fakultas',
                          value: (account.major ?? '').isNotEmpty
                              ? account.major!
                              : 'Belum diisi',
                          iconColor: accentColor,
                        ),
                        const Divider(height: 18),
                        _DetailRow(
                          icon: Icons.calendar_today_outlined,
                          label: 'Angkatan',
                          value: (account.cohort ?? '').isNotEmpty
                              ? account.cohort!
                              : 'Belum diisi',
                          iconColor: accentColor,
                        ),
                        if ((account.bio ?? '').isNotEmpty) ...[
                          const Divider(height: 18),
                          _DetailRow(
                            icon: Icons.notes_outlined,
                            label: isMahasiswa
                                ? 'Catatan Preferensi'
                                : 'Bio / Pengalaman',
                            value: account.bio!,
                            iconColor: accentColor,
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (account.hasPhone) ...[
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: account.phone!),
                          );
                          if (!context.mounted) return;
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Nomor WhatsApp/Telepon (${account.phone!}) disalin. Silakan hubungi untuk koordinasi.',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.copy, size: 18),
                        label: const Text('Salin Nomor WA / Telepon'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF0F766E),
                          side: const BorderSide(color: Color(0xFF0D9488)),
                          minimumSize: const Size(0, 44),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Tutup'),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color iconColor;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: iconColor),
        const SizedBox(width: 10),
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
        ),
      ],
    );
  }
}