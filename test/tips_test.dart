import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:psoriasis_care/data/daily_tips_pack.dart';
import 'package:psoriasis_care/models/personal_note.dart';
import 'package:psoriasis_care/models/public_tip.dart';
import 'package:psoriasis_care/services/draft_translator_service.dart';
import 'package:psoriasis_care/services/firebase_bootstrap.dart';
import 'package:psoriasis_care/services/firebase_tips_service.dart';
import 'package:psoriasis_care/services/public_tips_service.dart';

void main() {
  group('PublicTipsService & PublicTip', () {
    test('parses object wrapper with tips list accurately', () {
      const jsonStr = '''
      {
        "version": 1,
        "tips": [
          {
            "id": "t1",
            "category": "ত্বকের যত্ন",
            "title": "ময়েশ্চারাইজার",
            "content": "গোসলের পরপর লাগান।",
            "author": "টিম",
            "date": "2026-12-25"
          },
          {
            "title": "",
            "content": ""
          }
        ]
      }
      ''';

      final tips = PublicTipsService.parseTipsJson(jsonStr);
      expect(tips.length, 1);
      expect(tips.first.id, 't1');
      expect(tips.first.category, 'ত্বকের যত্ন');
      expect(tips.first.title, 'ময়েশ্চারাইজার');
      expect(tips.first.content, 'গোসলের পরপর লাগান।');
      expect(tips.first.author, 'টিম');
    });

    test('parses top-level array with safe defaults', () {
      const jsonStr = '[{"body": "পর্যাপ্ত পানি পান করুন।"}]';
      final tips = PublicTipsService.parseTipsJson(jsonStr);
      expect(tips.length, 1);
      expect(tips.first.id, 'tip_0');
      expect(tips.first.category, 'ত্বকের যত্ন');
      expect(tips.first.content, 'পর্যাপ্ত পানি পান করুন।');
      expect(PublicTip.fromJson(tips.first.toJson()).content,
          'পর্যাপ্ত পানি পান করুন।');
    });

    test('throws FormatException on invalid JSON structure', () {
      expect(
        () => PublicTipsService.parseTipsJson('{"hello": "world"}'),
        throwsFormatException,
      );
    });

    test('distinguishes auto and manual/author tip sources cleanly', () {
      final autoTip = PublicTip.fromJson({
        'id': 'a1',
        'title': 'দৈনিক টিপস',
        'content': 'পর্যাপ্ত পানি পান করুন।',
        'source': 'auto',
      });
      expect(autoTip.isAuto, isTrue);
      expect(autoTip.isManual, isFalse);
      expect(autoTip.sourceLabel, 'স্বয়ংক্রিয়');

      final manualTip = PublicTip.fromJson({
        'id': 'm1',
        'title': 'লেখকের টিপস',
        'content': 'ময়েশ্চারাইজার লাগান।',
        'source': 'manual',
      });
      expect(manualTip.isAuto, isFalse);
      expect(manualTip.isManual, isTrue);
      expect(manualTip.sourceLabel, 'লেখকের টিপস');

      final authorTip = PublicTip.fromJson({
        'id': 'm2',
        'title': 'অথর টিপস',
        'content': 'সুতির কাপড় পরুন।',
        'source': 'author',
      });
      expect(authorTip.isManual, isTrue);
      expect(authorTip.sourceLabel, 'লেখকের টিপস');

      final legacyTip = PublicTip.fromJson({
        'id': 'l1',
        'title': 'পুরানো টিপস',
        'content': 'নখ দিয়ে আঁশ তুলবেন না।',
      });
      expect(legacyTip.isAuto, isFalse);
      expect(legacyTip.sourceLabel, 'লেখকের টিপস');

      final formatted = manualTip.toFormattedJson();
      final reparsed = PublicTip.fromJson(
        Map<String, dynamic>.from(jsonDecode(formatted) as Map),
      );
      expect(reparsed.id, 'm1');
      expect(reparsed.source, 'manual');
      expect(reparsed.title, 'লেখকের টিপস');
    });

    test('resolves main feed first with feature-branch fallback', () {
      final urls = PublicTipsService.resolveCandidateUrls();
      expect(urls.first, contains('/main/public/tips.json'));
      expect(urls.length, greaterThanOrEqualTo(2));
      expect(urls[1], contains('/feat/tips-card-and-notes/public/tips.json'));
    });

    test('keeps custom feedUrl isolated when no fallbacks are given', () {
      final urls = PublicTipsService.resolveCandidateUrls(
        feedUrl: 'https://example.com/custom-tips.json',
      );
      expect(urls, ['https://example.com/custom-tips.json']);
    });

    test('falls back to secondary URL when primary returns HTTP 404', () async {
      final requestedUrls = <String>[];
      String? savedBody;
      const sampleJson =
          '{"version":1,"tips":[{"id":"t1","category":"ত্বকের যত্ন","title":"টিপস","content":"ময়েশ্চারাইজার ব্যবহার করুন।"}]}';

      final mockClient = MockClient((request) async {
        requestedUrls.add(request.url.toString());
        if (request.url.toString().contains('/main/')) {
          return http.Response('Not Found', 404);
        }
        return http.Response.bytes(
          utf8.encode(sampleJson),
          200,
          headers: const {'content-type': 'text/plain; charset=utf-8'},
        );
      });

      final result = await PublicTipsService.instance.fetchTips(
        feedUrl: 'https://example.com/main/public/tips.json',
        fallbackFeedUrls: const ['https://example.com/feat/public/tips.json'],
        client: mockClient,
        cacheLoader: () => const PublicTipsResult(
          tips: [],
          fetchedAt: null,
          fromCache: true,
        ),
        cacheSaver: ({required String jsonBody, required DateTime fetchedAt}) async {
          savedBody = jsonBody;
        },
      );

      expect(requestedUrls, [
        'https://example.com/main/public/tips.json',
        'https://example.com/feat/public/tips.json',
      ]);
      expect(result.fromCache, isFalse);
      expect(result.errorMessage, isNull);
      expect(result.tips.length, 1);
      expect(result.tips.first.content, 'ময়েশ্চারাইজার ব্যবহার করুন।');
      expect(savedBody, sampleJson);
    });

    test('returns cached tips with Bengali HTTP 404 error when all URLs fail',
        () async {
      const cachedTip = PublicTip(
        id: 'c1',
        title: 'ক্যাশড টিপস',
        content: 'পর্যাপ্ত পানি পান করুন।',
        category: 'খাবার/ট্রিগার',
      );
      final cachedTime = DateTime(2026, 12, 24, 10, 0);

      final mockClient = MockClient((_) async => http.Response('Not Found', 404));

      final result = await PublicTipsService.instance.fetchTips(
        feedUrl: 'https://example.com/main/public/tips.json',
        fallbackFeedUrls: const ['https://example.com/feat/public/tips.json'],
        client: mockClient,
        cacheLoader: () => PublicTipsResult(
          tips: [cachedTip],
          fetchedAt: cachedTime,
          fromCache: true,
        ),
        cacheSaver: ({required String jsonBody, required DateTime fetchedAt}) async {},
      );

      expect(result.fromCache, isTrue);
      expect(result.tips, hasLength(1));
      expect(result.tips.first.id, 'c1');
      expect(result.fetchedAt, cachedTime);
      expect(result.errorMessage, contains('HTTP 404'));
      expect(result.errorMessage, contains('সংরক্ষিত টিপস'));
    });

    test('returns clear Bengali HTTP 404 error when cache is empty', () async {
      final mockClient = MockClient((_) async => http.Response('Not Found', 404));

      final result = await PublicTipsService.instance.fetchTips(
        feedUrl: 'https://example.com/missing.json',
        client: mockClient,
        cacheLoader: () => const PublicTipsResult(
          tips: [],
          fetchedAt: null,
          fromCache: true,
        ),
        cacheSaver: ({required String jsonBody, required DateTime fetchedAt}) async {},
      );

      expect(result.fromCache, isTrue);
      expect(result.tips, isEmpty);
      expect(result.errorMessage, contains('HTTP 404'));
    });

    test('returns cached tips with offline message on network failure',
        () async {
      const cachedTip = PublicTip(
        id: 'c2',
        title: 'অফলাইন টিপস',
        content: 'সুতির পোশাক পরুন।',
        category: 'ত্বকের যত্ন',
      );
      final mockClient = MockClient((_) async => throw Exception('offline'));

      final result = await PublicTipsService.instance.fetchTips(
        feedUrl: 'https://example.com/tips.json',
        client: mockClient,
        cacheLoader: () => PublicTipsResult(
          tips: [cachedTip],
          fetchedAt: null,
          fromCache: true,
        ),
        cacheSaver: ({required String jsonBody, required DateTime fetchedAt}) async {},
      );

      expect(result.fromCache, isTrue);
      expect(result.tips, hasLength(1));
      expect(result.errorMessage, contains('ইন্টারনেট সংযোগ নেই'));
    });
  });

  group('PersonalNote', () {
    test('serializes and deserializes with pinned flag and timestamps', () {
      final created = DateTime(2026, 12, 25, 9, 30);
      final updated = DateTime(2026, 12, 25, 11, 15);
      final note = PersonalNote(
        id: 7,
        title: 'ডাক্তারের প্রশ্ন',
        content: 'নতুন ক্রিম কতদিন লাগাবো?',
        category: 'ডাক্তারের পরামর্শ',
        isPinned: true,
        createdAt: created,
        updatedAt: updated,
      );

      final map = note.toMap();
      expect(map['is_pinned'], 1);
      final restored = PersonalNote.fromMap(map);
      expect(restored.id, 7);
      expect(restored.title, 'ডাক্তারের প্রশ্ন');
      expect(restored.category, 'ডাক্তারের পরামর্শ');
      expect(restored.isPinned, isTrue);
      expect(restored.createdAt, created);
      expect(restored.updatedAt, updated);
    });

    test('handles missing optional fields cleanly for backup compatibility', () {
      final restored = PersonalNote.fromMap({
        'title': 'পুরানো নোট',
        'content': 'টেস্ট',
      });
      expect(restored.isPinned, isFalse);
      expect(restored.category, 'অন্যান্য');
      expect(restored.title, 'পুরানো নোট');
    });

    test('older backup payload without personal_notes defaults to empty list',
        () {
      final decoded = <String, dynamic>{
        'schema_version': 1,
        'symptoms': <dynamic>[],
      };
      final notes = ((decoded['personal_notes'] as List<dynamic>?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map(PersonalNote.fromMap)
          .toList();
      expect(notes, isEmpty);
    });
  });

  group('Firestore PublicTip mapping', () {
    test('fromFirestore handles string date, defaults, and createdByUid', () {
      final tip = PublicTip.fromFirestore('doc_123', {
        'title': 'ত্বক পরিষ্কার রাখুন',
        'content': 'হালকা সাবান ব্যবহার করুন।',
        'category': 'ত্বকের যত্ন',
        'author': 'সোরিয়াসিস সহায়িকা টিম',
        'date': '2026-12-25',
        'source': 'manual',
        'createdByUid': 'uid_admin',
      });
      expect(tip.id, 'doc_123');
      expect(tip.title, 'ত্বক পরিষ্কার রাখুন');
      expect(tip.category, 'ত্বকের যত্ন');
      expect(tip.date, '2026-12-25');
      expect(tip.isManual, isTrue);
      expect(tip.createdByUid, 'uid_admin');

      final updated = tip.copyWith(title: 'নতুন শিরোনাম');
      expect(updated.id, 'doc_123');
      expect(updated.title, 'নতুন শিরোনাম');
      expect(updated.content, 'হালকা সাবান ব্যবহার করুন।');
    });

    test('toFirestoreMap sets normalized source and preserves creator uid', () {
      const tip = PublicTip(
        id: 'd1',
        title: 'টিপস',
        content: 'বিস্তারিত',
        category: 'ঘুম ও চাপ',
        author: 'টিম',
        date: '2026-12-25',
        source: 'unknown',
      );
      final map = tip.toFirestoreMap(uid: 'admin_1', isNew: true);
      expect(map['source'], 'manual');
      expect(map['createdByUid'], 'admin_1');
      expect(map.containsKey('createdAt'), isTrue);
      expect(map.containsKey('updatedAt'), isTrue);

      final editMap = tip.toFirestoreMap(uid: 'admin_2', isNew: false);
      expect(editMap.containsKey('createdAt'), isFalse);
      expect(editMap.containsKey('updatedAt'), isTrue);
    });
  });

  group('FirebaseBootstrap diagnostics', () {
    test('reports all missing required keys when empty or whitespace', () {
      final missing = FirebaseBootstrap.computeMissingKeys(
        apiKey: '',
        appId: '   ',
        messagingSenderId: '\n',
        projectId: '',
      );
      expect(missing, [
        FirebaseBootstrap.keyApiKey,
        FirebaseBootstrap.keyAppId,
        FirebaseBootstrap.keyMessagingSenderId,
        FirebaseBootstrap.keyProjectId,
      ]);
    });

    test('reports only exact empty keys when partially configured', () {
      final missing = FirebaseBootstrap.computeMissingKeys(
        apiKey: 'demo-key',
        appId: '',
        messagingSenderId: '123456',
        projectId: '   ',
      );
      expect(missing, [
        FirebaseBootstrap.keyAppId,
        FirebaseBootstrap.keyProjectId,
      ]);
    });

    test('returns empty list when all four required keys are set', () {
      final missing = FirebaseBootstrap.computeMissingKeys(
        apiKey: 'demo-key',
        appId: '1:123:android:abc',
        messagingSenderId: '123456',
        projectId: 'demo-project',
      );
      expect(missing, isEmpty);
    });
  });

  group('FirebaseTipsService.formatAuthError', () {
    test('preserves exact code and message for unknown errors', () {
      final text = FirebaseTipsService.formatAuthError(
        'unknown',
        message: 'An internal error has occurred. [ API_KEY_INVALID ]',
      );
      expect(text, contains('code: unknown'));
      expect(text, contains('message: An internal error has occurred. [ API_KEY_INVALID ]'));
    });

    test('includes Bengali guidance alongside code and message for known codes', () {
      final text = FirebaseTipsService.formatAuthError(
        'invalid-credential',
        message: 'The supplied auth credential is incorrect.',
      );
      expect(text, contains('ইমেইল বা পাসওয়ার্ড সঠিক নয়।'));
      expect(text, contains('code: invalid-credential'));
      expect(text, contains('The supplied auth credential is incorrect.'));
    });

    test('falls back safely when code is empty and message is null', () {
      final text = FirebaseTipsService.formatAuthError('  ');
      expect(text, contains('code: unknown'));
      expect(text, isNot(contains('message:')));
    });
  });

  group('DailyTipsPack', () {
    test('provides at least 30 bilingual tips across all 4 categories', () {
      expect(DailyTipsPack.dailyTipsCount, 1);
      expect(DailyTipsPack.tips.length, greaterThanOrEqualTo(30));

      final categories = DailyTipsPack.tips.map((t) => t.category).toSet();
      expect(
        categories,
        containsAll([
          'ত্বকের যত্ন',
          'খাবার/ট্রিগার',
          'ঘুম ও চাপ',
          'ডাক্তারের পরামর্শ',
        ]),
      );

      for (final tip in DailyTipsPack.tips) {
        expect(tip.isAuto, isTrue);
        expect(tip.titleBn.trim(), isNotEmpty);
        expect(tip.bodyBn.trim(), isNotEmpty);
        expect(tip.titleEn.trim(), isNotEmpty);
        expect(tip.bodyEn.trim(), isNotEmpty);
      }
    });

    test('rotates deterministically by YYYY-MM-DD and stamps the date', () {
      final a1 = DailyTipsPack.getTodayTip(dateIso: '2026-12-31');
      final a2 = DailyTipsPack.getTodayTip(date: DateTime(2026, 12, 31));
      final next = DailyTipsPack.getTodayTip(dateIso: '2027-01-01');

      expect(a1.id, a2.id);
      expect(a1.date, '2026-12-31');
      expect(next.date, '2027-01-01');
      expect(next.id, isNot(a1.id));
    });
  });

  group('PublicTip bilingual support & safe fallback', () {
    test('uses EN fields when present and falls back to BN when EN is missing', () {
      final bilingual = PublicTip.fromFirestore('doc_bi', {
        'title_bn': 'গোসলের পর ময়েশ্চারাইজার',
        'body_bn': 'ত্বক ভেজা থাকতেই লাগান।',
        'title_en': 'Moisturize after bath',
        'body_en': 'Apply while skin is damp.',
        'category': 'ত্বকের যত্ন',
        'source': 'manual',
      });
      expect(bilingual.localizedTitle(false), 'গোসলের পর ময়েশ্চারাইজার');
      expect(bilingual.localizedBody(false), 'ত্বক ভেজা থাকতেই লাগান।');
      expect(bilingual.localizedTitle(true), 'Moisturize after bath');
      expect(bilingual.localizedBody(true), 'Apply while skin is damp.');
      expect(bilingual.hasEnglishTranslation, isTrue);
      expect(bilingual.localizedSourceLabel(true), 'Admin Extra');
      expect(bilingual.localizedSourceLabel(false), 'অ্যাডমিন টিপস');

      final bnOnly = PublicTip.fromFirestore('doc_bn', {
        'title': 'গোসলের পরপরই ময়েশ্চারাইজার লাগান',
        'content': 'শুষ্কতা কমাতে এটি খুব জরুরি।',
        'category': 'ত্বকের যত্ন',
      });
      expect(bnOnly.hasEnglishTranslation, isFalse);
      expect(bnOnly.localizedTitle(true), 'গোসলের পরপরই ময়েশ্চারাইজার লাগান');
      expect(bnOnly.localizedBody(true), 'শুষ্কতা কমাতে এটি খুব জরুরি।');
    });

    test('toFirestoreMap preserves legacy keys alongside bilingual fields', () {
      const tip = PublicTip(
        id: 'x1',
        title: 'বাংলা শিরোনাম',
        content: 'বাংলা বিস্তারিত',
        titleBn: 'বাংলা শিরোনাম',
        bodyBn: 'বাংলা বিস্তারিত',
        titleEn: 'English Title',
        bodyEn: 'English body',
        category: 'ত্বকের যত্ন',
        author: 'টিম',
        date: '2026-12-31',
        source: 'manual',
      );
      final map = tip.toFirestoreMap(uid: 'admin_uid', isNew: true);
      expect(map['title'], 'বাংলা শিরোনাম');
      expect(map['content'], 'বাংলা বিস্তারিত');
      expect(map['title_bn'], 'বাংলা শিরোনাম');
      expect(map['body_bn'], 'বাংলা বিস্তারিত');
      expect(map['title_en'], 'English Title');
      expect(map['body_en'], 'English body');
      expect(map['source'], 'manual');
    });
  });

  group('DraftTranslatorService', () {
    test('splits long text cleanly within maxChars limit', () {
      final longText = List.generate(
        20,
        (i) => 'এটি সোরিয়াসিস যত্নের একটি দীর্ঘ বাংলা বাক্য নম্বর $i।',
      ).join(' ');
      final chunks = DraftTranslatorService.splitIntoChunks(longText, maxChars: 160);
      expect(chunks.length, greaterThan(1));
      for (final c in chunks) {
        expect(c.length, lessThanOrEqualTo(160));
        expect(c.trim(), isNotEmpty);
      }
    });

    test('parses valid MyMemory JSON and decodes HTML entities', () {
      final raw = jsonEncode({
        'responseStatus': 200,
        'responseData': {
          'translatedText': 'Don&#39;t scratch &amp; keep skin moisturized.',
        },
      });
      final out = DraftTranslatorService.parseMyMemoryResponse(raw);
      expect(out, "Don't scratch & keep skin moisturized.");
    });

    test('throws DraftTranslationException on non-200 responseStatus', () {
      final raw = jsonEncode({
        'responseStatus': 429,
        'responseData': {'translatedText': ''},
      });
      expect(
        () => DraftTranslatorService.parseMyMemoryResponse(raw),
        throwsA(isA<DraftTranslationException>()),
      );
    });

    test('translateBnToEn handles empty text and mocked HTTP success/failure', () async {
      final emptyResult = await DraftTranslatorService.instance.translateBnToEn('   ');
      expect(emptyResult, isEmpty);

      final okClient = MockClient((req) async {
        expect(req.url.queryParameters['langpair'], 'bn|en');
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'responseStatus': 200,
              'responseData': {
                'translatedText': 'Apply moisturizer right after bathing',
              },
            }),
          ),
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      });
      final okResult = await DraftTranslatorService.instance.translateBnToEn(
        'গোসলের পরপরই ময়েশ্চারাইজার লাগান',
        client: okClient,
      );
      expect(okResult, 'Apply moisturizer right after bathing');

      final errClient = MockClient((_) async => http.Response('Server Error', 500));
      expect(
        () => DraftTranslatorService.instance.translateBnToEn(
          'গোসলের পরপরই ময়েশ্চারাইজার লাগান',
          client: errClient,
        ),
        throwsA(isA<DraftTranslationException>()),
      );
    });
  });
}
