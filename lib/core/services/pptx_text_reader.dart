import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// Mengambil teks dari file .pptx. File .pptx sebenarnya arsip zip berisi
/// XML; teks slide ada di ppt/slides/slideN.xml. Gambar dan diagram belum
/// dibaca (itu tugas AI nanti).
class PptxTextReader {
  PptxTextReader._();

  static final RegExp _slideName = RegExp(r'^ppt/slides/slide(\d+)\.xml$');
  static final RegExp _paragraph = RegExp(r'<a:p[ >].*?</a:p>', dotAll: true);
  static final RegExp _run =
      RegExp(r'<a:t(?:\s[^>]*)?>(.*?)</a:t>', dotAll: true);

  static String extractText(Uint8List bytes) {
    final archive = ZipDecoder().decodeBytes(bytes);

    final slides = <int, String>{};
    for (final file in archive) {
      if (!file.isFile) continue;
      final match = _slideName.firstMatch(file.name);
      if (match == null) continue;
      slides[int.parse(match.group(1)!)] =
          utf8.decode(file.content as List<int>, allowMalformed: true);
    }

    final numbers = slides.keys.toList()..sort();
    final out = StringBuffer();
    for (final n in numbers) {
      final lines = <String>[];
      for (final p in _paragraph.allMatches(slides[n]!)) {
        final text = _run
            .allMatches(p.group(0)!)
            .map((m) => _unescape(m.group(1)!))
            .join();
        if (text.trim().isNotEmpty) lines.add(text.trim());
      }
      if (lines.isEmpty) continue;
      out.writeln('Slide $n.');
      out.writeln(lines.join('\n'));
      out.writeln();
    }
    return out.toString().trim();
  }

  static String _unescape(String s) => s
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'")
      .replaceAll('&amp;', '&');
}