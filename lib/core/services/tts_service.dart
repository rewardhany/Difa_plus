import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  TtsService._();
  static final TtsService instance = TtsService._();

  final FlutterTts _tts = FlutterTts();
  bool _ready = false;
  bool _voiceSelected = false;
  int _speechSession = 0;

  Future<void> _init() async {
    if (!_ready) {
      try {
        await _tts.awaitSpeakCompletion(true);
        await _tts.setLanguage('id-ID');
        await _tts.setVolume(1.0);

        final isDesktopOrWeb = kIsWeb ||
            defaultTargetPlatform == TargetPlatform.windows ||
            defaultTargetPlatform == TargetPlatform.macOS ||
            defaultTargetPlatform == TargetPlatform.linux;
        await _tts.setSpeechRate(isDesktopOrWeb ? 0.95 : 0.5);
        await _tts.setPitch(1.0);
      } catch (e) {
        debugPrint('TTS init error: $e');
      }
      _ready = true;
    }

    if (!_voiceSelected) {
      await _selectIndonesianVoice();
    }
  }

  Future<void> _selectIndonesianVoice() async {
    try {
      final rawVoices = await _tts.getVoices;
      if (rawVoices is! List || rawVoices.isEmpty) return;

      Map<String, String>? bestVoice;
      for (final item in rawVoices) {
        if (item is! Map) continue;
        final name = (item['name'] ?? '').toString();
        final locale = (item['locale'] ?? '').toString();
        final lowerName = name.toLowerCase();
        final lowerLocale = locale.toLowerCase().replaceAll('_', '-');

        final isIndonesian =
            lowerLocale.startsWith('id') || lowerName.contains('indonesia');
        if (!isIndonesian) continue;

        final candidate = {'name': name, 'locale': locale};
        if (lowerName.contains('google')) {
          bestVoice = candidate;
          break;
        }
        bestVoice ??= candidate;
      }

      if (bestVoice != null) {
        await _tts.setVoice(bestVoice);
        _voiceSelected = true;
        debugPrint('TTS pakai voice: $bestVoice');
      }
    } catch (e) {
      debugPrint('TTS select voice error: $e');
    }
  }

  List<String> _splitChunks(String text, {int maxLen = 2800}) {
    final cleaned = text.trim();
    if (cleaned.length <= maxLen) return [cleaned];

    final chunks = <String>[];
    var remaining = cleaned;
    while (remaining.length > maxLen) {
      var cutIndex = remaining.lastIndexOf('. ', maxLen);
      if (cutIndex == -1) cutIndex = remaining.lastIndexOf('\n', maxLen);
      if (cutIndex == -1) cutIndex = remaining.lastIndexOf(' ', maxLen);
      if (cutIndex <= 0) cutIndex = maxLen;

      chunks.add(remaining.substring(0, cutIndex + 1).trim());
      remaining = remaining.substring(cutIndex + 1).trim();
    }
    if (remaining.isNotEmpty) chunks.add(remaining);
    return chunks;
  }

  Future<void> speak(String text) async {
    if (text.trim().isEmpty) return;
    final session = ++_speechSession;
    try {
      await _init();
      await _tts.stop();
      final chunks = _splitChunks(text);
      for (final chunk in chunks) {
        if (session != _speechSession) break;
        await _tts.speak(chunk);
      }
    } catch (e) {
      debugPrint('TTS speak error: $e');
    }
  }

  Future<void> stop() async {
    _speechSession++;
    try {
      await _tts.stop();
    } catch (e) {
      debugPrint('TTS stop error: $e');
    }
  }
}