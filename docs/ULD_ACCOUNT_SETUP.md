# Panduan Setup Akun Unit Layanan Disabilitas (ULD)

Dokumen ini menjelaskan prosedur pendaftaran, pengkonfigurasian, dan pengelolaan akun administrator **Unit Layanan Disabilitas (ULD)** pada aplikasi Difa+.

---

## 1. Konsep Akun ULD

Akun ULD merupakan peran khusus (role `uld`) yang memiliki hak akses penuh untuk:
- Memantau statistik mahasiswa disabilitas dan pendamping.
- Mengelola laporan hambatan/fasilitas kampus (`campus_reports`).
- Memantau permintaan pendampingan (`companion_requests`).
- Mengakses profil mahasiswa disabilitas secara agregat & detail demi penyediaan akomodasi yang layak.

---

## 2. Pembuatan Akun ULD di Firebase Console

Demi alasan keamanan, registrasi mandiri publik hanya menyediakan peran **Mahasiswa** dan **Pendamping**. Akun ULD dibuat atau ditetapkan secara manual oleh Administrator Firebase.

### Langkah-Langkah Manual:
1. Masuk ke **[Firebase Console](https://console.firebase.google.com/)**.
2. Buka proyek **Difa+**.
3. Pindah ke **Authentication** > **Users** > Klik **Add User**.
4. Masukkan **Email** (contoh: `uld@kampus.ac.id`) dan **Password**.
5. Salin `UID` dari pengguna yang baru dibuat.
6. Pindah ke **Firestore Database** > Koleksi `users` > Tambahkan Dokumen Baru dengan ID berupa `UID` pengguna tersebut.
7. Isi field berikut:
   ```json
   {
     "email": "uld@kampus.ac.id",
     "fullName": "Unit Layanan Disabilitas",
     "role": "uld",
     "createdAt": "2026-11-27T00:00:00.000Z"
   }
   ```

---

## 3. Keamanan & Rule Firestore

Security Rules (`firestore.rules`) memastikan fungsi `isULD()` memverifikasi bahwa akun ULD yang sah ada di dokumen Firestore:

```firestore
function isULD() {
  return isSignedIn() &&
    exists(/databases/$(database)/documents/users/$(request.auth.uid)) &&
    get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'uld';
}
```

Dengan rule ini:
- Pengguna dengan role `uld` dapat membaca daftar `users` dan `disability_profiles` mahasiswa.
- Mahasiswa biasa hanya bisa membaca dan mengubah profil miliknya sendiri.

---

## 4. Alur Login & Navigation Guard (`RoleGuard`)

Saat akun ULD berhasil login:
1. `AuthController` memuat data user dari Firestore.
2. `goAfterAuth` mengenali role `uld` dan secara otomatis mengarahkan ke halaman `/uld` (`UldDashboardPage`).
3. Routing `/uld` dilindungi oleh `RoleGuard(allowedRoles: {UserRole.uld}, redirectTo: '/home')` untuk mencegah akses tanpa otoritas.
