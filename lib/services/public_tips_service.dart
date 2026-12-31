import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/public_tip.dart';
import 'settings_service.dart';

class PublicTipsResult {
  final List<PublicTip> tips;
  final DateTime? fetchedAt;
  final bool fromCache;
  final String? errorMessage;

  const PublicTipsResult({
    required this.tips,
    required this.fetchedAt,
    required this.fromCache,
    this.errorMessage,
  });
}

typedef CachedTipsLoader = PublicTipsResult Function();
typedef CachedTipsSaver = Future<void> Function({
  required String jsonBody,
  required DateTime fetchedAt,
});

/// Read-only public tips fetcher backed by GitHub raw JSON URLs.
///
/// Uses zero tokens, PATs, or private credentials. Can be overridden at build
/// time via `--dart-define=TIPS_FEED_URL=<https://...>`.
///
/// When using the default repository feed, it prefers the `main` branch raw URL
/// and falls back to the feature branch raw URL if `main` returns HTTP 404
/// (for example, before the feature PR is merged into `main`).
class PublicTipsService {
  static final PublicTipsService instance = PublicTipsService._internal();
  PublicTipsService._internal();

  static const String _primaryMainFeedUrl =
      'https://raw.githubusercontent.com/wahabbiswas/psoriasis-care/main/public/tips.json';

  static const String defaultFeedUrl = String.fromEnvironment(
    'TIPS_FEED_URL',
    defaultValue: _primaryMainFeedUrl,
  );

  /// Fallback public raw URLs tried only when using the default `main` feed.
  static const List<String> defaultFallbackFeedUrls = [
    'https://raw.githubusercontent.com/wahabbiswas/psoriasis-care/feat/tips-card-and-notes/public/tips.json',
  ];

  static const Duration _timeout = Duration(seconds: 10);

  /// Parses either a JSON array `[...]` or an object with a `"tips"` list.
  static List<PublicTip> parseTipsJson(String rawJson) {
    final decoded = jsonDecode(rawJson);
    final List<dynamic> list;
    if (decoded is List) {
      list = decoded;
    } else if (decoded is Map<String, dynamic> && decoded['tips'] is List) {
      list = decoded['tips'] as List<dynamic>;
    } else {
      throw const FormatException('অবৈধ টিপস JSON ফরম্যাট।');
    }

    final result = <PublicTip>[];
    for (int i = 0; i < list.length; i++) {
      final item = list[i];
      if (item is Map<String, dynamic>) {
        final tip = PublicTip.fromJson(item, fallbackIndex: i);
        if (tip.title.isNotEmpty || tip.content.isNotEmpty) {
          result.add(tip);
        }
      }
    }
    // Keep newest dated tips (e.g., today's daily tip) at the top, preserving
    // original order for tips that share the same date or omit a date.
    final indexed = result.asMap().entries.toList()
      ..sort((a, b) {
        final dateCmp = b.value.date.compareTo(a.value.date);
        if (dateCmp != 0) return dateCmp;
        return a.key.compareTo(b.key);
      });
    return indexed.map((e) => e.value).toList();
  }

  PublicTipsResult loadCachedTips() {
    final raw = SettingsService.instance.cachedPublicTipsJson;
    final fetchedAt = SettingsService.instance.cachedPublicTipsFetchedAt;
    if (raw.isEmpty) {
      return PublicTipsResult(
        tips: const [],
        fetchedAt: fetchedAt,
        fromCache: true,
      );
    }
    try {
      return PublicTipsResult(
        tips: parseTipsJson(raw),
        fetchedAt: fetchedAt,
        fromCache: true,
      );
    } catch (_) {
      return const PublicTipsResult(
        tips: [],
        fetchedAt: null,
        fromCache: true,
      );
    }
  }

  /// Resolves the ordered list of candidate URLs to try for a fetch request.
  static List<String> resolveCandidateUrls({
    String? feedUrl,
    List<String>? fallbackFeedUrls,
  }) {
    final primary = (feedUrl ?? defaultFeedUrl).trim();
    final List<String> fallbacks;
    if (fallbackFeedUrls != null) {
      fallbacks = fallbackFeedUrls;
    } else if (feedUrl == null && primary == _primaryMainFeedUrl) {
      fallbacks = defaultFallbackFeedUrls;
    } else {
      fallbacks = const [];
    }

    final seen = <String>{};
    final ordered = <String>[];
    for (final raw in [primary, ...fallbacks]) {
      final cleaned = raw.trim();
      if (cleaned.isNotEmpty && seen.add(cleaned)) {
        ordered.add(cleaned);
      }
    }
    return ordered;
  }

  Future<PublicTipsResult> fetchTips({
    String? feedUrl,
    List<String>? fallbackFeedUrls,
    http.Client? client,
    CachedTipsLoader? cacheLoader,
    CachedTipsSaver? cacheSaver,
  }) async {
    final cached = (cacheLoader ?? loadCachedTips)();
    final saveCache = cacheSaver ?? SettingsService.instance.setCachedPublicTips;
    final candidates = resolveCandidateUrls(
      feedUrl: feedUrl,
      fallbackFeedUrls: fallbackFeedUrls,
    );

    final validUris = <Uri>[];
    for (final candidate in candidates) {
      final uri = Uri.tryParse(candidate);
      if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
        validUris.add(uri);
      }
    }

    if (validUris.isEmpty) {
      return PublicTipsResult(
        tips: cached.tips,
        fetchedAt: cached.fetchedAt,
        fromCache: true,
        errorMessage: cached.tips.isNotEmpty
            ? 'টিপস ফিডের URL সঠিক নয় — সংরক্ষিত টিপস দেখানো হচ্ছে।'
            : 'টিপস ফিডের URL সঠিক নয়।',
      );
    }

    final httpClient = client ?? http.Client();
    final ownsClient = client == null;
    int? lastStatusCode;
    bool hadFormatError = false;
    bool hadNetworkError = false;

    try {
      for (final uri in validUris) {
        try {
          final response = await httpClient.get(
            uri,
            headers: const {'Accept': 'application/json'},
          ).timeout(_timeout);

          if (response.statusCode != 200) {
            lastStatusCode = response.statusCode;
            continue;
          }

          final body = utf8.decode(response.bodyBytes);
          final tips = parseTipsJson(body);
          final now = DateTime.now();
          await saveCache(
            jsonBody: body,
            fetchedAt: now,
          );
          return PublicTipsResult(
            tips: tips,
            fetchedAt: now,
            fromCache: false,
          );
        } on FormatException {
          hadFormatError = true;
          continue;
        } catch (_) {
          hadNetworkError = true;
          continue;
        }
      }

      final String errorMessage;
      if (lastStatusCode != null) {
        final statusText = lastStatusCode == 404
            ? 'টিপস ফিড পাওয়া যায়নি (HTTP 404)'
            : 'টিপস লোড করা যায়নি (HTTP $lastStatusCode)';
        errorMessage = cached.tips.isNotEmpty
            ? '$statusText — সংরক্ষিত টিপস দেখানো হচ্ছে। পরে আবার চেষ্টা করুন।'
            : '$statusText। পরে আবার চেষ্টা করুন।';
      } else if (hadFormatError) {
        errorMessage = cached.tips.isNotEmpty
            ? 'টিপসের নতুন তথ্য পড়তে সমস্যা হয়েছে — সংরক্ষিত টিপস দেখানো হচ্ছে।'
            : 'টিপসের তথ্য পড়তে সমস্যা হয়েছে। পরে আবার চেষ্টা করুন।';
      } else if (hadNetworkError) {
        errorMessage = cached.tips.isNotEmpty
            ? 'ইন্টারনেট সংযোগ নেই — অফলাইনে সংরক্ষিত টিপস দেখানো হচ্ছে।'
            : 'ইন্টারনেট সংযোগ পাওয়া যায়নি। অনলাইনে এসে টেনে রিফ্রেশ করুন।';
      } else {
        errorMessage = cached.tips.isNotEmpty
            ? 'টিপস আপডেট করা যায়নি — সংরক্ষিত টিপস দেখানো হচ্ছে।'
            : 'টিপস লোড করা যায়নি। পরে আবার চেষ্টা করুন।';
      }

      return PublicTipsResult(
        tips: cached.tips,
        fetchedAt: cached.fetchedAt,
        fromCache: true,
        errorMessage: errorMessage,
      );
    } finally {
      if (ownsClient) {
        httpClient.close();
      }
    }
  }
}
