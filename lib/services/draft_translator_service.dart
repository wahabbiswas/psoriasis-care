import 'dart:convert';

import 'package:http/http.dart' as http;

class DraftTranslationException implements Exception {
  final String message;
  const DraftTranslationException(this.message);

  @override
  String toString() => message;
}

/// Optional on-demand Bengali -> English draft translator used strictly when
/// the admin taps "Translate to EN" in the publish/edit form.
///
/// Uses the free, keyless MyMemory translation endpoint so zero API keys,
/// tokens, or credentials are bundled in the APK. Draft output is always placed
/// into editable `title_en` / `body_en` fields for human review before saving.
/// Never called automatically for regular readers or personal notes.
class DraftTranslatorService {
  static final DraftTranslatorService instance =
      DraftTranslatorService._internal();
  DraftTranslatorService._internal();

  static const String _endpoint = 'https://api.mymemory.translated.net/get';
  static const int _maxChunkChars = 420;
  static const Duration _timeout = Duration(seconds: 12);

  /// Splits long text cleanly along sentence/line/word boundaries so requests
  /// stay well within MyMemory's 500-char query limit.
  static List<String> splitIntoChunks(String input, {int maxChars = _maxChunkChars}) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return const [];
    if (trimmed.length <= maxChars) return [trimmed];

    final chunks = <String>[];
    final lines = trimmed.split('\n');
    final buffer = StringBuffer();

    void flush() {
      final s = buffer.toString().trim();
      if (s.isNotEmpty) chunks.add(s);
      buffer.clear();
    }

    for (final line in lines) {
      final cleanLine = line.trim();
      if (cleanLine.isEmpty) {
        if (buffer.isNotEmpty) flush();
        continue;
      }

      if (cleanLine.length <= maxChars) {
        if (buffer.isEmpty) {
          buffer.write(cleanLine);
        } else if (buffer.length + 1 + cleanLine.length <= maxChars) {
          buffer.write('\n$cleanLine');
        } else {
          flush();
          buffer.write(cleanLine);
        }
        continue;
      }

      // Line itself exceeds maxChars: split on Bengali danda/period/words.
      final words = cleanLine.split(RegExp(r'\s+'));
      for (final word in words) {
        if (buffer.isEmpty) {
          buffer.write(word);
        } else if (buffer.length + 1 + word.length <= maxChars) {
          buffer.write(' $word');
        } else {
          flush();
          buffer.write(word);
        }
      }
    }
    flush();
    return chunks;
  }

  static String parseMyMemoryResponse(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const DraftTranslationException('অনুবাদ সার্ভারে অপ্রত্যাশিত তথ্য পাওয়া গেছে।');
    }
    final status = decoded['responseStatus'];
    if (status is num && status.toInt() != 200) {
      throw DraftTranslationException(
        'অনুবাদ করা যায়নি (HTTP ${status.toInt()})। অনুগ্রহ করে নিজে ইংরেজি লিখুন।',
      );
    }
    final responseData = decoded['responseData'];
    if (responseData is Map<String, dynamic>) {
      final text = (responseData['translatedText'] ?? '').toString().trim();
      if (text.isNotEmpty) {
        return _unescapeHtmlBasic(text);
      }
    }
    throw const DraftTranslationException('খসড়া ইংরেজি অনুবাদ পাওয়া যায়নি।');
  }

  static String _unescapeHtmlBasic(String input) {
    return input
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>');
  }

  Future<String> translateBnToEn(
    String text, {
    http.Client? client,
  }) async {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return '';

    final chunks = splitIntoChunks(cleaned);
    final httpClient = client ?? http.Client();
    final ownsClient = client == null;
    try {
      final translatedParts = <String>[];
      for (final chunk in chunks) {
        final uri = Uri.parse(_endpoint).replace(
          queryParameters: {
            'q': chunk,
            'langpair': 'bn|en',
          },
        );
        final response = await httpClient
            .get(uri, headers: const {'Accept': 'application/json'})
            .timeout(_timeout);

        if (response.statusCode != 200) {
          throw DraftTranslationException(
            'অনুবাদ সার্ভারে সমস্যা হয়েছে (HTTP ${response.statusCode})। নিজে ইংরেজি লিখুন।',
          );
        }
        final body = utf8.decode(response.bodyBytes);
        translatedParts.add(parseMyMemoryResponse(body));
      }
      return translatedParts.join('\n').trim();
    } on DraftTranslationException {
      rethrow;
    } catch (_) {
      throw const DraftTranslationException(
        'ইন্টারনেট বা অনুবাদ সার্ভারে সংযোগ হয়নি। ইন্টারনেট পরীক্ষা করুন অথবা নিজে ইংরেজি লিখুন।',
      );
    } finally {
      if (ownsClient) {
        httpClient.close();
      }
    }
  }
}
