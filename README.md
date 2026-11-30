# Difa+ — Fase 1 (Auth + Adaptive Profile)

Implementasi UC-01 Register Account, UC-02 Login, UC-03 Set Disability
Profile, dan UC-04 Load Accessibility Profile — sesuai Use Case,
Activity Diagram, dan Sequence Diagram pada laporan RPL Kelompok 3.

## Cakupan Fase 1 & Phase B (ULD Dashboard)

| Use Case / Fitur | Status |
|---|---|
| UC-01 Register Account | ✅ Implemented |
| UC-02 Login | ✅ Implemented |
| UC-03 Set Disability Profile | ✅ Implemented (3 dari 5 kategori) |
| UC-04 Load Accessibility Profile | ✅ Implemented |
| Phase B — Role ULD (`uld`) & Dashboard ULD (`/uld`) | ✅ Implemented |
| UC-05 – UC-16 | ⏳ Fase 2 dan seterusnya |

Kategori disabilitas yang sudah punya efek UI nyata di Fase 1: **netra**,
**fisik**. Kategori **intelektual** dan **mental/
psikososial** sudah ada di model (`DisabilityCategory`) tapi belum
ditampilkan sebagai pilihan di `ProfilePage` sampai fitur pendukungnya
(ringkasan bahasa sederhana, mode fokus) dibangun di Fase 2+.

### Phase B: Peran ULD (`uld`) & Rute `/uld`

- **Peran `uld` (`UserRole.uld`)**: Akun staf Unit Layanan Disabilitas (ULD) yang dibuat melalui Firebase Console (`docs/ULD_ACCOUNT_SETUP.md`) dan tidak tersedia pada registrasi mandiri publik.
- **Rute `/uld` (`UldDashboardPage`)**: Dilindungi oleh `RoleGuard(allowedRoles: {UserRole.uld}, redirectTo: '/home')`. Setelah login melalui `AuthController` dan `goAfterAuth()` (`routeAfterLogin()`), pengguna dengan role `uld` langsung diarahkan ke `/uld` tanpa memuat profil disabilitas pribadi.
- **Fitur Dashboard ULD (`lib/pages/uld/` & `UldController`)**:
  - **Ringkasan (`UldOverviewTab`)**: Statistik jumlah mahasiswa, pendamping, sebaran kategori disabilitas (`netra`, `fisik`), laporan baru/diproses/terlambat (>72 jam), serta permintaan pendampingan yang menunggu.
  - **Laporan (`UldReportsTab`)**: Daftar laporan fasilitas kampus (`campus_reports`) dengan filter status (`Semua`, `Baru`, `Diproses`, `Selesai`, `Terlambat`) dan detail laporan.
  - **Pendamping (`UldCompanionsTab`)**: Daftar pendamping aktif dan permintaan pendampingan (`companion_requests`).
  - **Mahasiswa (`UldUsersTab`)**: Pencarian daftar mahasiswa dan detail profil disabilitasnya (`disability_profiles`).
- **Proteksi Rute Mahasiswa/Pendamping**: Rute `/home` dilindungi oleh `RoleGuard(allowedRoles: {UserRole.mahasiswa, UserRole.pendamping}, redirectTo: '/uld')`.

## Setup

1. **Install Flutter SDK** (stable channel) — ikuti
   [flutter.dev/docs/get-started/install](https://docs.flutter.dev/get-started/install).

2. **Buat project Firebase** di [console.firebase.google.com](https://console.firebase.google.com),
   aktifkan:
   - Authentication → sign-in method → Email/Password
   - Firestore Database → mulai dalam mode test (ganti rules sebelum
     deploy sungguhan — lihat bagian Firestore Rules di bawah)

3. **Hubungkan project ke Firebase:**
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   Ini akan membuat file `lib/firebase_options.dart` secara otomatis
   (jangan ditulis manual).

4. **Install dependency:**
   ```bash
   flutter pub get
   ```

5. **Jalankan:**
   ```bash
   flutter run
   ```

## Firestore Rules (Minimum Production & ULD)

Aturan Firestore (`firestore.rules`) mendukung pemisahan hak akses antara Mahasiswa, Pendamping, dan staf ULD:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    function isSignedIn() { return request.auth != null; }
    function isOwner(uid) { return isSignedIn() && request.auth.uid == uid; }
    function isULD() {
      return isSignedIn() &&
        exists(/databases/$(database)/documents/users/$(request.auth.uid)) &&
        get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'uld';
    }

    match /users/{uid} {
      allow read: if isOwner(uid) || isULD();
      allow write: if isOwner(uid) || isULD();
    }
    match /disability_profiles/{uid} {
      allow read: if isOwner(uid) || isULD();
      allow write: if isOwner(uid);
    }
    match /campus_reports/{reportId} {
      allow read, write: if isSignedIn();
    }
    match /companion_requests/{requestId} {
      allow read, write: if isSignedIn();
    }
    match /campus_locations/{locationId} {
      allow read: if true;
      allow write: if isULD();
    }
  }
}
```

Petunjuk setup akun ULD dapat dilihat di `docs/ULD_ACCOUNT_SETUP.md`.

## Struktur Folder

Mengikuti pola Boundary–Control–Entity dari Sequence Diagram:

```
lib/
├── models/            # Entity (UserAccount, SessionToken, DisabilityProfile, CampusReport, CompanionRequest)
├── controllers/       # Control (Registration, Auth, Profile, Accessibility, UldController)
├── pages/             # Boundary (RegisterPage, LoginPage, ProfilePage, HomePage, uld/)
├── services_external/ # Aktor sekunder (DatabaseKampusService)
└── core/              # Shared: theme, firebase service, reusable widgets, role guard
```

Nama class di kode ini **sengaja disamakan persis** dengan nama
participant di dokumen Sequence Diagram P6, supaya dosen (atau
anggota kelompok lain) bisa langsung mencocokkan dokumen ke kode
tanpa perlu menerjemahkan ulang.

## Yang masih stub / simulasi di Fase 1

- `DatabaseKampusService.saveDisabilityData()` — belum terhubung ke
  sistem informasi akademik kampus sungguhan, selalu mengembalikan
  `true`. Ganti isi method ini saat integrasi nyata tersedia.
- Enkripsi data disabilitas level-aplikasi (NFR Security) baru
  mengandalkan enkripsi bawaan Firestore (at-rest & in-transit).
  Kalau dosen minta bukti enkripsi eksplisit, ini titik yang perlu
  ditambah di Fase 2.

## Lanjut ke Fase 2

Lihat `accessible_theme.dart` dan `disability_profile.dart` — dua
file ini jadi titik ekstensi utama saat menambah kategori
intelektual & mental/psikososial, serta fitur navigasi (UC-05–08),
AI Learning Assistant (UC-09), dan Buddy System (UC-12–14).
# Difa_plus
