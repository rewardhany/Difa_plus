import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/services/firebase_service.dart';
import '../core/services/pptx_text_reader.dart';
import '../core/services/tts_service.dart';
import '../services_external/ai_conversion_service.dart';

enum ConversionStatus { idle, converting, success, error, cancelled }

/// Entitas MaterialConversion untuk menyimpan riwayat hasil konversi AI (UC-09).
class ConversionHistoryItem {
  final String id;
  final String fileName;
  final String resultText;
  final DateTime createdAt;

  const ConversionHistoryItem({
    required this.id,
    required this.fileName,
    required this.resultText,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'fileName': fileName,
        'resultText': resultText,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ConversionHistoryItem.fromJson(Map<String, dynamic> map) {
    return ConversionHistoryItem(
      id: map['id'] as String? ?? '',
      fileName: map['fileName'] as String? ?? 'Materi Kuliah',
      resultText: map['resultText'] as String? ?? '',
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// Control untuk UC-09 Convert Course Material.
/// Mewujudkan IConversion: convertMaterial() dan cancelConversion()
/// pada Component Diagram P10, dilengkapi penyimpanan riwayat lokal per akun.
class ConversionController extends ChangeNotifier {
  static const int _maxPdfBytes = 15 * 1024 * 1024;
  static const int _maxHistoryItems = 20;

  ConversionStatus _status = ConversionStatus.idle;
  String? _fileName;
  String? _resultText;
  String? _errorMessage;
  String? _activeHistoryId;
  List<ConversionHistoryItem> _history = const [];

  // Penanda proses yang sedang berjalan, dipakai untuk membatalkan.
  int _runId = 0;

  ConversionController() {
    loadHistory();
  }

  ConversionStatus get status => _status;
  String? get fileName => _fileName;
  String? get resultText => _resultText;
  String? get errorMessage => _errorMessage;
  String? get activeHistoryId => _activeHistoryId;
  List<ConversionHistoryItem> get history => _history;

  String get _storageKey {
    final uid = FirebaseService.instance.currentUid ?? 'guest';
    return 'difa_plus_conversion_history_v1_$uid';
  }

  /// Memuat riwayat konversi dari penyimpanan lokal.
  Future<void> loadHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) {
        _history = const [];
      } else {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _history = decoded
            .map((e) =>
                ConversionHistoryItem.fromJson(e as Map<String, dynamic>))
            .where((item) => item.resultText.isNotEmpty)
            .toList();
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Gagal memuat riwayat konversi: $e');
    }
  }

  Future<void> _saveToHistory(String fileName, String resultText) async {
    try {
      final item = ConversionHistoryItem(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        fileName: fileName,
        resultText: resultText,
        createdAt: DateTime.now(),
      );
      final updated = [item, ..._history];
      if (updated.length > _maxHistoryItems) {
        updated.removeRange(_maxHistoryItems, updated.length);
      }
      _history = updated;
      _activeHistoryId = item.id;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode(updated.map((e) => e.toJson()).toList()),
      );
    } catch (e) {
      debugPrint('Gagal menyimpan riwayat konversi: $e');
    }
  }

  /// Membuka kembali item dari riwayat tanpa perlu unggah ulang file.
  Future<void> selectHistory(ConversionHistoryItem item) async {
    if (_status == ConversionStatus.converting) return;
    await TtsService.instance.stop();
    _fileName = item.fileName;
    _resultText = item.resultText;
    _errorMessage = null;
    _activeHistoryId = item.id;
    _status = ConversionStatus.success;
    notifyListeners();
  }

  /// Menghapus satu item riwayat.
  Future<void> deleteHistory(String id) async {
    try {
      final updated = _history.where((e) => e.id != id).toList();
      _history = updated;
      if (_activeHistoryId == id) {
        _activeHistoryId = null;
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode(updated.map((e) => e.toJson()).toList()),
      );
      notifyListeners();
    } catch (e) {
      debugPrint('Gagal menghapus riwayat konversi: $e');
    }
  }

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
    _activeHistoryId = null;

    // Determine Conversion Format: format didukung?
    final lowerName = file.name.toLowerCase();
    final isTxt = lowerName.endsWith('.txt');
    final isPptx = lowerName.endsWith('.pptx');
    final isPdf = lowerName.endsWith('.pdf');
    if (!isTxt && !isPptx && !isPdf) {
      _status = ConversionStatus.error;
      _errorMessage =
          'Format file belum didukung. Saat ini .txt, .pptx, dan .pdf.';
      notifyListeners();
      return;
    }

    final runId = ++_runId;
    _status = ConversionStatus.converting;
    notifyListeners();

    try {
      final bytes = await file.readAsBytes();
      final String result;

      if (isPdf) {
        if (bytes.length > _maxPdfBytes) {
          _errorMessage = 'File PDF terlalu besar (maksimal sekitar 15 MB).';
          _status = ConversionStatus.error;
          notifyListeners();
          return;
        }
        result = await AiConversionService.instance.processPdf(
          bytes: bytes,
          targetFormat: 'audio',
        );
      } else {
        final text = isPptx
            ? PptxTextReader.extractText(bytes)
            : utf8.decode(bytes, allowMalformed: true);
        if (text.trim().isEmpty) {
          _errorMessage = 'Tidak ada teks yang bisa dibaca di file ini.';
          _status = ConversionStatus.error;
          notifyListeners();
          return;
        }
        result = await AiConversionService.instance.processConversion(
          material: text,
          targetFormat: 'audio',
        );
      }

      if (runId != _runId) return; // dibatalkan saat proses berjalan
      _resultText = result;
      _status = ConversionStatus.success;
      await _saveToHistory(file.name, result);
    } catch (e) {
      debugPrint('Konversi gagal: $e');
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