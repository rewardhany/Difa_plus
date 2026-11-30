/// Aktor sekunder "AI Conversion Service" pada UC-09.
/// Mewujudkan IAIConversion.processConversion(material, targetFormat)
/// dari Component Diagram P10.
///
/// Versi sementara (stub): belum memanggil AI sungguhan. Isi fungsi ini
/// nanti diganti panggilan Gemini; bagian lain aplikasi tidak perlu berubah.
class AiConversionService {
  AiConversionService._();
  static final AiConversionService instance = AiConversionService._();

  /// Mengubah [material] menjadi teks yang siap dibacakan sesuai
  /// [targetFormat]. Mengembalikan hasil konversi, atau melempar Exception
  /// bila gagal.
  Future<String> processConversion({
    required String material,
    required String targetFormat,
  }) async {
    // Pura-pura memproses supaya status loading dan tombol Batal
    // nanti bisa dicoba.
    await Future.delayed(const Duration(seconds: 1));
    return material;
  }
}