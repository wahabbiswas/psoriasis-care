import 'package:flutter_test/flutter_test.dart';
import 'package:psoriasis_care/models/personal_note.dart';
import 'package:psoriasis_care/models/public_tip.dart';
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
}
