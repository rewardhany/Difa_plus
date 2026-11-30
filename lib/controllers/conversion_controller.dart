import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../core/services/tts_service.dart';
import '../services_external/ai_conversion_service.dart';
import '../core/services/pptx_text_reader.dart';

enum ConversionStatus { idle, converting, success, error, cancelled }

/// Control untuk UC-09 Convert Course Material.
/// Mewujudkan IConversion: convertMaterial() dan cancelConversion()
/// pada Component Diagram P10.
class ConversionController extends ChangeNotifier {
  ConversionStatus _status = ConversionStatus.idle;
  String? _fileName;
  String? _resultText;
  String? _errorMessage;

  // Penanda proses yang sedang berjalan, dipakai untuk membatalkan.
  int _runId = 0;

  ConversionStatus get status => _status;
  String? get fileName => _fileName;
  String? get resultText => _resultText;
  String? get errorMessage => _errorMessage;

  /// Mahasiswa memilih materi (Select/Upload Course Material).
  Future<void> pickMaterial() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'pptx', 'txt'],
    );
    if (files.isEmpty) return; // pemilih file ditutup tanpa memilih

    final file = files.first;
    _fileName = file.name;
    _resultText = null;
    _errorMessage = null;

    // Determine Conversion Format: format didukung?
        final lowerName = file.name.toLowerCase();
    final isTxt = lowerName.endsWith('.txt');
    final isPptx = lowerName.endsWith('.pptx');
    if (!isTxt && !isPptx) {
      _status = ConversionStatus.error;
      _errorMessage =
          'Format file belum didukung. Saat ini baru file .txt dan .pptx.';
      notifyListeners();
      return;
    }

    final runId = ++_runId;
    _status = ConversionStatus.converting;
    notifyListeners();

    try {
      final bytes = await file.readAsBytes();
            final text = isPptx
          ? PptxTextReader.extractText(bytes)
          : utf8.decode(bytes, allowMalformed: true);
      if (text.trim().isEmpty) {
        _errorMessage = 'Tidak ada teks yang bisa dibaca di file ini.';
        _status = ConversionStatus.error;
        notifyListeners();
        return;
      }
      final result = await AiConversionService.instance.processConversion(
        material: text,
        targetFormat: 'audio',
      );
      if (runId != _runId) return; // dibatalkan saat proses berjalan
      _resultText = result;
      _status = ConversionStatus.success;
    } catch (_) {
      if (runId != _runId) return;
      _errorMessage = 'Konversi gagal. Silakan coba lagi.';
      _status = ConversionStatus.error;
    }
    notifyListeners();
  }

  /// Cancel Conversion.
  void cancelConversion() {
    if (_status != ConversionStatus.converting) return;
    _runId++;
    _status = ConversionStatus.cancelled;
    notifyListeners();
  }

  /// Access Converted Material: membacakan hasil konversi.
  Future<void> speak() async {
    final text = _resultText;
    if (text == null) return;
    await TtsService.instance.speak(text);
  }

  Future<void> stop() => TtsService.instance.stop();

  @override
  void dispose() {
    TtsService.instance.stop();
    super.dispose();
  }
}