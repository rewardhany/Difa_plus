import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';

/// Aktor sekunder "AI Conversion Service" pada UC-09.
/// Mewujudkan IAIConversion.processConversion(material, targetFormat)
/// dari Component Diagram P10.
class AiConversionService {
  AiConversionService._();
  static final AiConversionService instance = AiConversionService._();

  /// Model Gemini aktif di Firebase AI Logic yang mendukung PDF & free tier.
  static const String _modelName = 'gemini-3.5-flash-lite';

  static const String _pdfPrompt =
      'Kamu membantu mahasiswa tunanetra belajar. Ubah isi dokumen ini '
      'menjadi teks narasi bahasa Indonesia yang enak dibacakan dengan '
      'suara. Sampaikan seluruh isi penting secara berurutan. Untuk '
      'gambar, diagram, grafik, dan tabel, jelaskan isinya dengan kata-kata '
      'yang singkat dan jelas. Jangan memakai simbol markdown seperti '
      'tanda bintang atau pagar. Jangan menambah informasi yang tidak ada '
      'di dokumen.';

  GenerativeModel? _model;
  GenerativeModel get _gemini =>
      _model ??= FirebaseAI.googleAI().generativeModel(model: _modelName);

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