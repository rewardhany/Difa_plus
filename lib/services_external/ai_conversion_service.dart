import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_app_check/firebase_app_check.dart'; ///added in 1/12/2026

/// Aktor sekunder "AI Conversion Service" pada UC-09.
/// Mewujudkan IAIConversion.processConversion(material, targetFormat)
/// dari Component Diagram P10.
class AiConversionService {
  AiConversionService._();
  static final AiConversionService instance = AiConversionService._();

  /// Nama model Gemini. Kalau ditolak (model tidak ditemukan atau butuh
  /// billing), ganti di sini dengan nama lain dari daftar model Firebase
  /// AI Logic yang tidak butuh billing.
  static const String _modelName = 'gemini-3.6-flash';

  static const String _pdfPrompt =
      'Kamu membantu mahasiswa tunanetra belajar. Ubah isi dokumen ini '
      'menjadi teks narasi bahasa Indonesia yang enak dibacakan dengan '
      'suara. Sampaikan seluruh isi penting secara berurutan. Untuk '
      'gambar, diagram, grafik, dan tabel, jelaskan isinya dengan kata-kata '
      'yang singkat dan jelas. Jangan memakai simbol markdown seperti '
      'tanda bintang atau pagar. Jangan menambah informasi yang tidak ada '
      'di dokumen.';

  GenerativeModel? _model;
  GenerativeModel get _gemini => _model ??= FirebaseAI.googleAI(
      appCheck: FirebaseAppCheck.instance,
      ).generativeModel(model: _modelName);

  /// Untuk teks biasa (TXT, PPTX). Sementara masih versi pura-pura.
  Future<String> processConversion({
    required String material,
    required String targetFormat,
  }) async {
    await Future.delayed(const Duration(seconds: 1));
    return material;
  }

  /// Untuk PDF: dikirim ke Gemini, hasilnya narasi siap dibacakan.
  Future<String> processPdf({
    required Uint8List bytes,
    required String targetFormat,
  }) async {
    final response = await _gemini.generateContent([
      Content.multi([
        TextPart(_pdfPrompt),
        InlineDataPart('application/pdf', bytes),
      ]),
    ]);
    final text = response.text;
    if (text == null || text.trim().isEmpty) {
      throw Exception('Gemini tidak mengembalikan teks.');
    }
    return text;
  }
}