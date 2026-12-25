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

/// Read-only public tips fetcher backed by a configurable GitHub raw JSON URL.
///
/// Uses zero tokens, PATs, or private credentials. Can be overridden at build
/// time via `--dart-define=TIPS_FEED_URL=<https://...>`.
class PublicTipsService {
  static final PublicTipsService instance = PublicTipsService._internal();
  PublicTipsService._internal();

  static const String defaultFeedUrl = String.fromEnvironment(
    'TIPS_FEED_URL',
    defaultValue:
        'https://raw.githubusercontent.com/wahabbiswas/psoriasis-care/main/public/tips.json',
  );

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
    return result;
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

  Future<PublicTipsResult> fetchTips({
    String? feedUrl,
    http.Client? client,
  }) async {
    final target = (feedUrl ?? defaultFeedUrl).trim();
    final cached = loadCachedTips();

    final uri = Uri.tryParse(target);
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
      return PublicTipsResult(
        tips: cached.tips,
        fetchedAt: cached.fetchedAt,
        fromCache: true,
        errorMessage: 'টিপস ফিডের URL সঠিক নয়।',
      );
    }

    final httpClient = client ?? http.Client();
    final ownsClient = client == null;
    try {
      final response = await httpClient.get(
        uri,
        headers: const {'Accept': 'application/json'},
      ).timeout(_timeout);

      if (response.statusCode != 200) {
        return PublicTipsResult(
          tips: cached.tips,
          fetchedAt: cached.fetchedAt,
          fromCache: true,
          errorMessage:
              'টিপস লোড করা যায়নি (HTTP ${response.statusCode})। পরে আবার চেষ্টা করুন।',
        );
      }

      final body = utf8.decode(response.bodyBytes);
      final tips = parseTipsJson(body);
      final now = DateTime.now();
      await SettingsService.instance.setCachedPublicTips(
        jsonBody: body,
        fetchedAt: now,
      );
      return PublicTipsResult(
        tips: tips,
        fetchedAt: now,
        fromCache: false,
      );
    } on FormatException {
      return PublicTipsResult(
        tips: cached.tips,
        fetchedAt: cached.fetchedAt,
        fromCache: true,
        errorMessage: 'টিপসের তথ্য পড়তে সমস্যা হয়েছে।',
      );
    } catch (_) {
      return PublicTipsResult(
        tips: cached.tips,
        fetchedAt: cached.fetchedAt,
        fromCache: true,
        errorMessage: cached.tips.isNotEmpty
            ? 'ইন্টারনেট সংযোগ নেই — অফলাইনে সংরক্ষিত টিপস দেখানো হচ্ছে।'
            : 'ইন্টারনেট সংযোগ পাওয়া যায়নি। অনলাইনে এসে টেনে রিফ্রেশ করুন।',
      );
    } finally {
      if (ownsClient) {
        httpClient.close();
      }
    }
  }
}
