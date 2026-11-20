import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'pdf_highlights.dart';

/// The highlights of each PDF, kept by file name and size in
/// shared_preferences (ADR-0008, AC-18): `pdf_hl_<name>_<size>` per file and
/// `pdf_hl_index` listing the keys, the most recently saved last. At most
/// [maxFiles] files are kept; the oldest go first, but never a file marked
/// in progress. None of the methods throws.
class PdfHighlightStore {
  PdfHighlightStore();

  static const maxFiles = 20;
  static const indexKey = 'pdf_hl_index';

  // Shared by every store: the import in progress must outlive the object.
  static final Set<String> _inProgress = {};

  static String keyFor(String name, int size) => 'pdf_hl_${name}_$size';

  /// Protects the file's highlights from being dropped to make room.
  void markInProgress(String name, int size) => _inProgress.add(keyFor(name, size));

  void unmark(String name, int size) => _inProgress.remove(keyFor(name, size));

  Future<PdfHighlights> load(String name, int size) async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(keyFor(name, size));
      if (raw == null) return PdfHighlights.empty;
      return PdfHighlights.fromJson(jsonDecode(raw));
    } catch (e) {
      debugPrint('VOCAB: PDF highlights load failed ($e)');
      return PdfHighlights.empty;
    }
  }

  /// Saves [highlights]; none left means the file is cleared.
  Future<void> save(String name, int size, PdfHighlights highlights) async {
    if (highlights.isEmpty) return clear(name, size);
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = keyFor(name, size);
      final index = _readIndex(prefs)..remove(key);
      index.add(key);
      var i = 0;
      while (index.length > maxFiles && i < index.length) {
        final old = index[i];
        if (old == key || _inProgress.contains(old)) {
          i++;
          continue;
        }
        index.removeAt(i);
        await prefs.remove(old);
      }
      await prefs.setString(key, jsonEncode(highlights.toJson()));
      await prefs.setString(indexKey, jsonEncode(index));
    } catch (e) {
      debugPrint('VOCAB: PDF highlights save failed ($e)');
    }
  }

  Future<void> clear(String name, int size) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = keyFor(name, size);
      await prefs.remove(key);
      final index = _readIndex(prefs);
      if (index.remove(key)) await prefs.setString(indexKey, jsonEncode(index));
    } catch (e) {
      debugPrint('VOCAB: PDF highlights clear failed ($e)');
    }
  }

  List<String> _readIndex(SharedPreferences prefs) {
    try {
      final raw = prefs.getString(indexKey);
      if (raw == null) return [];
      final j = jsonDecode(raw);
      return j is List ? [for (final k in j) if (k is String) k] : [];
    } catch (_) {
      return [];
    }
  }
}
