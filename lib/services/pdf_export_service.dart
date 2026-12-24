import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/medication.dart';
import '../models/prescription.dart';
import '../models/progress_photo.dart';
import '../models/symptom_entry.dart';
import '../models/trigger_entry.dart';
import '../theme/app_theme.dart';
import '../utils/bengali_format.dart';
import '../utils/constants.dart';

class PdfReportRequest {
  final String patientName;
  final String doctorName;
  final DateTime fromDate;
  final DateTime toDate;
  final List<SymptomEntry> symptoms;
  final List<TriggerEntry> triggers;
  final List<Medication> medications;
  final List<Prescription> prescriptions;
  final List<ProgressPhoto> photos;
  final bool includePhotos;
  final bool includePrescriptions;

  const PdfReportRequest({
    required this.patientName,
    required this.doctorName,
    required this.fromDate,
    required this.toDate,
    required this.symptoms,
    required this.triggers,
    required this.medications,
    required this.prescriptions,
    required this.photos,
    this.includePhotos = true,
    this.includePrescriptions = true,
  });
}

/// Generates an A4 PDF where every Bengali page is rendered with Flutter's
/// HarfBuzz text shaper (via Canvas/TextPainter) using the bundled HindSiliguri
/// font, guaranteeing accurate conjuncts (যুক্তাক্ষর) and vowel signs (কার-চিহ্ন).
class PdfExportService {
  static final PdfExportService instance = PdfExportService._internal();
  PdfExportService._internal();

  static const double _pageWidth = 1240; // ~150 DPI A4 width
  static const double _pageHeight = 1754; // ~150 DPI A4 height
  static const double _margin = 72;
  static const double _contentWidth = _pageWidth - (_margin * 2);
  static const double _footerTop = _pageHeight - 86;

  Future<Uint8List> generateReportPdf(PdfReportRequest request) async {
    final pageBytes = <Uint8List>[];

    // Page 1: Header + Summary KPIs + Trend Chart + Top Triggers
    pageBytes.add(await _renderOverviewPage(request));

    // Symptom Table Pages (up to 16 rows per page)
    if (request.symptoms.isNotEmpty) {
      final chunks = _chunkList(request.symptoms, 16);
      for (int i = 0; i < chunks.length; i++) {
        pageBytes.add(await _renderSymptomTablePage(
          request,
          chunks[i],
          partIndex: i + 1,
          totalParts: chunks.length,
        ));
      }
    }

    // Triggers & Medications Page
    if (request.triggers.isNotEmpty || request.medications.isNotEmpty) {
      pageBytes.add(await _renderTriggersAndMedsPage(request));
    }

    // Progress Photo Grid Pages (4 photos per page)
    if (request.includePhotos && request.photos.isNotEmpty) {
      final existingPhotos = request.photos
          .where((ph) => File(ph.imagePath).existsSync())
          .take(12)
          .toList();
      final photoChunks = _chunkList(existingPhotos, 4);
      for (int i = 0; i < photoChunks.length; i++) {
        pageBytes.add(await _renderPhotoGridPage(
          photoChunks[i],
          title: 'অগ্রগতির ছবি জার্নাল',
          subtitle:
              'অংশ ${BnFormat.digits(i + 1)} / ${BnFormat.digits(photoChunks.length)}',
        ));
      }
    }

    // Prescription Vault Pages (2 prescriptions per page)
    if (request.includePrescriptions && request.prescriptions.isNotEmpty) {
      final existingRx = request.prescriptions
          .where((rx) => File(rx.imagePath).existsSync())
          .take(8)
          .toList();
      final rxChunks = _chunkList(existingRx, 2);
      for (int i = 0; i < rxChunks.length; i++) {
        pageBytes.add(await _renderPrescriptionPage(
          rxChunks[i],
          partIndex: i + 1,
          totalParts: rxChunks.length,
        ));
      }
    }

    // Stamp page numbers on top-level PDF using full-bleed high-DPI PNG pages.
    final doc = pw.Document(
      title: '${AppConstants.appNameBn} - স্বাস্থ্য রিপোর্ট',
      author: AppConstants.appNameEn,
    );

    final totalPages = pageBytes.length;
    for (int i = 0; i < totalPages; i++) {
      final stamped = await _stampPageNumber(
        pageBytes[i],
        pageNo: i + 1,
        totalPages: totalPages,
      );
      final img = pw.MemoryImage(stamped);
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.FullPage(
            ignoreMargins: true,
            child: pw.Image(img, fit: pw.BoxFit.contain),
          ),
        ),
      );
    }

    return doc.save();
  }

  Future<Uint8List> _stampPageNumber(
    Uint8List rawPagePng, {
    required int pageNo,
    required int totalPages,
  }) async {
    final codec = await ui.instantiateImageCodec(rawPagePng);
    final frame = await codec.getNextFrame();
    final baseImage = frame.image;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawImage(baseImage, Offset.zero, Paint());

    _drawText(
      canvas,
      'পৃষ্ঠা ${BnFormat.digits(pageNo)} / ${BnFormat.digits(totalPages)}',
      Offset(_pageWidth - _margin - 180, _pageHeight - 54),
      180,
      fontSize: 19,
      color: AppColors.textMuted,
      fontWeight: FontWeight.w500,
      align: TextAlign.right,
    );

    final picture = recorder.endRecording();
    final outImage =
        await picture.toImage(_pageWidth.toInt(), _pageHeight.toInt());
    final data = await outImage.toByteData(format: ui.ImageByteFormat.png);

    baseImage.dispose();
    outImage.dispose();
    return data!.buffer.asUint8List();
  }

  Future<Uint8List> _renderOverviewPage(PdfReportRequest req) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    _drawPageBase(canvas);

    // Header banner
    final headerRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(_margin, _margin, _contentWidth, 168),
      Radius.circular(22),
    );
    canvas.drawRRect(headerRect, Paint()..color = AppColors.primary);

    _drawText(
      canvas,
      '${AppConstants.appNameBn} (${AppConstants.appNameEn})',
      Offset(_margin + 36, _margin + 30),
      _contentWidth - 72,
      fontSize: 38,
      color: Colors.white,
      fontWeight: FontWeight.w700,
    );
    _drawText(
      canvas,
      'ব্যক্তিগত সোরিয়াসিস পর্যবেক্ষণ ও চিকিৎসকের জন্য সারসংক্ষেপ রিপোর্ট',
      Offset(_margin + 36, _margin + 86),
      _contentWidth - 72,
      fontSize: 22,
      color: Color(0xFFD8F0EE),
      fontWeight: FontWeight.w400,
    );
    _drawText(
      canvas,
      'সময়কাল: ${BnFormat.dateFull(req.fromDate)} থেকে ${BnFormat.dateFull(req.toDate)}',
      Offset(_margin + 36, _margin + 122),
      _contentWidth - 72,
      fontSize: 20,
      color: Colors.white,
      fontWeight: FontWeight.w600,
    );

    double y = _margin + 196;

    // Patient metadata card
    _drawRoundedCard(canvas, Rect.fromLTWH(_margin, y, _contentWidth, 98),
        fill: AppColors.primarySoft);
    final patientLabel = req.patientName.trim().isEmpty
        ? 'উল্লেখ করা হয়নি'
        : req.patientName.trim();
    final doctorLabel = req.doctorName.trim().isEmpty
        ? 'উল্লেখ করা হয়নি'
        : req.doctorName.trim();

    _drawText(
      canvas,
      'রোগীর নাম: $patientLabel',
      Offset(_margin + 28, y + 18),
      _contentWidth * 0.5 - 28,
      fontSize: 22,
      color: AppColors.textPrimary,
      fontWeight: FontWeight.w600,
    );
    _drawText(
      canvas,
      'চিকিৎসক: $doctorLabel',
      Offset(_margin + _contentWidth * 0.5, y + 18),
      _contentWidth * 0.5 - 28,
      fontSize: 22,
      color: AppColors.textPrimary,
      fontWeight: FontWeight.w600,
    );
    _drawText(
      canvas,
      'রিপোর্ট তৈরির তারিখ: ${BnFormat.dateFull(DateTime.now())}',
      Offset(_margin + 28, y + 56),
      _contentWidth - 56,
      fontSize: 19,
      color: AppColors.textSecondary,
    );
    y += 126;

    // Section: Summary counts & averages
    _drawText(
      canvas,
      'সারসংক্ষেপ পরিসংখ্যান',
      Offset(_margin, y),
      _contentWidth,
      fontSize: 28,
      color: AppColors.primaryDark,
      fontWeight: FontWeight.w700,
    );
    y += 48;

    final avgOverall = req.symptoms.isEmpty
        ? 0.0
        : req.symptoms.map((e) => e.overallSeverity).reduce((a, b) => a + b) /
            req.symptoms.length;
    final avgItch = req.symptoms.isEmpty
        ? 0.0
        : req.symptoms.map((e) => e.itch).reduce((a, b) => a + b) /
            req.symptoms.length;
    final avgRedness = req.symptoms.isEmpty
        ? 0.0
        : req.symptoms.map((e) => e.redness).reduce((a, b) => a + b) /
            req.symptoms.length;
    final avgScaling = req.symptoms.isEmpty
        ? 0.0
        : req.symptoms.map((e) => e.scaling).reduce((a, b) => a + b) /
            req.symptoms.length;

    final cardGap = 20.0;
    final cardW = (_contentWidth - cardGap * 3) / 4;
    _drawKpiCard(
      canvas,
      Rect.fromLTWH(_margin, y, cardW, 130),
      'গড় তীব্রতা',
      req.symptoms.isEmpty ? '—' : '${BnFormat.decimal(avgOverall)} / ১০',
      req.symptoms.isEmpty ? 'তথ্য নেই' : BnFormat.severityLabel(avgOverall),
      AppColors.forSeverity(avgOverall),
    );
    _drawKpiCard(
      canvas,
      Rect.fromLTWH(_margin + (cardW + cardGap), y, cardW, 130),
      'গড় চুলকানি',
      req.symptoms.isEmpty ? '—' : BnFormat.decimal(avgItch),
      'মোট ${BnFormat.digits(req.symptoms.length)}টি লগ',
      AppColors.primary,
    );
    _drawKpiCard(
      canvas,
      Rect.fromLTWH(_margin + (cardW + cardGap) * 2, y, cardW, 130),
      'গড় লালচে ভাব',
      req.symptoms.isEmpty ? '—' : BnFormat.decimal(avgRedness),
      'আঁশ ওঠা: ${req.symptoms.isEmpty ? "—" : BnFormat.decimal(avgScaling)}',
      AppColors.accent,
    );
    _drawKpiCard(
      canvas,
      Rect.fromLTWH(_margin + (cardW + cardGap) * 3, y, cardW, 130),
      'সংরক্ষিত তথ্য',
      BnFormat.digits(req.triggers.length),
      'ট্রিগার • ${BnFormat.digits(req.medications.length)} ওষুধ',
      AppColors.info,
    );
    y += 164;

    // Trend Chart
    _drawText(
      canvas,
      'লক্ষণের তীব্রতার গতিপ্রকৃতি (০–১০ স্কেল)',
      Offset(_margin, y),
      _contentWidth,
      fontSize: 26,
      color: AppColors.primaryDark,
      fontWeight: FontWeight.w700,
    );
    y += 44;

    final chartRect = Rect.fromLTWH(_margin, y, _contentWidth, 290);
    _drawRoundedCard(canvas, chartRect, fill: Colors.white);
    _drawTrendChart(canvas, chartRect.deflate(28), req.symptoms);
    y += 326;

    // Top Triggers Bars
    _drawText(
      canvas,
      'প্রধান ট্রিগারসমূহ',
      Offset(_margin, y),
      _contentWidth,
      fontSize: 26,
      color: AppColors.primaryDark,
      fontWeight: FontWeight.w700,
    );
    y += 44;

    final triggerCounts = <String, int>{};
    for (final t in req.triggers) {
      final key = t.triggerName.trim().isEmpty ? t.category : t.triggerName;
      triggerCounts[key] = (triggerCounts[key] ?? 0) + 1;
    }
    final topTriggers = triggerCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (topTriggers.isEmpty) {
      _drawRoundedCard(
        canvas,
        Rect.fromLTWH(_margin, y, _contentWidth, 90),
        fill: AppColors.background,
      );
      _drawText(
        canvas,
        'এই সময়কালে কোনো ট্রিগার নথিভুক্ত করা হয়নি।',
        Offset(_margin + 28, y + 28),
        _contentWidth - 56,
        fontSize: 21,
        color: AppColors.textSecondary,
      );
      y += 120;
    } else {
      final shown = topTriggers.take(5).toList();
      final maxVal = shown.first.value.toDouble();
      final boxH = 44.0 + shown.length * 52.0;
      _drawRoundedCard(
        canvas,
        Rect.fromLTWH(_margin, y, _contentWidth, boxH),
        fill: Colors.white,
      );
      double by = y + 26;
      for (final entry in shown) {
        _drawText(
          canvas,
          entry.key,
          Offset(_margin + 26, by),
          330,
          fontSize: 21,
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w500,
        );
        final barLeft = _margin + 370;
        final barMaxW = _contentWidth - 490;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(barLeft, by + 6, barMaxW, 20),
            Radius.circular(10),
          ),
          Paint()..color = AppColors.primaryLight,
        );
        final fillW = (entry.value / maxVal) * barMaxW;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(barLeft, by + 6, fillW < 18 ? 18 : fillW, 20),
            Radius.circular(10),
          ),
          Paint()..color = AppColors.primary,
        );
        _drawText(
          canvas,
          '${BnFormat.digits(entry.value)} বার',
          Offset(barLeft + barMaxW + 16, by),
          90,
          fontSize: 20,
          color: AppColors.primaryDark,
          fontWeight: FontWeight.w600,
          align: TextAlign.right,
        );
        by += 52;
      }
      y += boxH + 34;
    }

    // Active medication quick summary if space remains
    if (y + 160 < _footerTop) {
      _drawText(
        canvas,
        'চলমান ওষুধসমূহ (${BnFormat.digits(req.medications.where((m) => m.isActive).length)}টি)',
        Offset(_margin, y),
        _contentWidth,
        fontSize: 26,
        color: AppColors.primaryDark,
        fontWeight: FontWeight.w700,
      );
      y += 42;
      final activeMeds = req.medications.where((m) => m.isActive).take(4).toList();
      if (activeMeds.isEmpty) {
        _drawText(
          canvas,
          'কোনো সক্রিয় ওষুধের রিমাইন্ডার নেই।',
          Offset(_margin, y),
          _contentWidth,
          fontSize: 20,
          color: AppColors.textSecondary,
        );
      } else {
        for (final med in activeMeds) {
          if (y + 42 > _footerTop) break;
          _drawText(
            canvas,
            '• ${med.name} (${med.type}) — ${med.dosage.isEmpty ? "নির্দেশনা অনুযায়ী" : med.dosage} • ${BnFormat.time12(med.hour, med.minute)}',
            Offset(_margin + 8, y),
            _contentWidth - 16,
            fontSize: 20,
            color: AppColors.textPrimary,
            maxLines: 1,
          );
          y += 38;
        }
      }
    }

    _drawFooter(canvas);
    return _finishPage(recorder);
  }

  Future<Uint8List> _renderSymptomTablePage(
    PdfReportRequest req,
    List<SymptomEntry> rows, {
    required int partIndex,
    required int totalParts,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    _drawPageBase(canvas);

    double y = _margin;
    _drawSubHeader(
      canvas,
      'দৈনিক লক্ষণের বিস্তারিত তালিকা',
      totalParts > 1
          ? 'অংশ ${BnFormat.digits(partIndex)} / ${BnFormat.digits(totalParts)}'
          : '${BnFormat.digits(req.symptoms.length)}টি এন্ট্রি',
      y,
    );
    y += 96;

    // Table header
    final colWidths = <double>[180, 95, 105, 95, 85, 120, 416];
    final headers = <String>[
      'তারিখ',
      'চুলকানি',
      'লালচে',
      'আঁশ',
      'ব্যথা',
      'গড় স্কোর',
      'আক্রান্ত স্থান ও নোট',
    ];

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(_margin, y, _contentWidth, 56),
        Radius.circular(10),
      ),
      Paint()..color = AppColors.primary,
    );

    double cx = _margin;
    for (int i = 0; i < headers.length; i++) {
      _drawText(
        canvas,
        headers[i],
        Offset(cx + 10, y + 14),
        colWidths[i] - 20,
        fontSize: 19,
        color: Colors.white,
        fontWeight: FontWeight.w600,
        align: i >= 1 && i <= 5 ? TextAlign.center : TextAlign.left,
      );
      cx += colWidths[i];
    }
    y += 62;

    for (int r = 0; r < rows.length; r++) {
      final item = rows[r];
      const rowH = 82.0;
      if (y + rowH > _footerTop) break;

      final bg = r.isEven ? Colors.white : AppColors.primarySoft;
      canvas.drawRect(
        Rect.fromLTWH(_margin, y, _contentWidth, rowH),
        Paint()..color = bg,
      );
      canvas.drawLine(
        Offset(_margin, y + rowH),
        Offset(_margin + _contentWidth, y + rowH),
        Paint()
          ..color = AppColors.border
          ..strokeWidth = 1,
      );

      final extraParts = <String>[];
      if (item.affectedAreas.isNotEmpty) {
        extraParts.add(item.affectedAreas.take(3).join(', '));
      }
      if (item.notes.trim().isNotEmpty) {
        extraParts.add(item.notes.trim());
      }
      final extraText = extraParts.isEmpty ? '—' : extraParts.join(' • ');

      final dateStr = BnFormat.dateShort(BnFormat.parseIsoDate(item.date));
      final overall = item.overallSeverity;

      cx = _margin;
      final vals = <String>[
        dateStr,
        BnFormat.digits(item.itch),
        BnFormat.digits(item.redness),
        BnFormat.digits(item.scaling),
        BnFormat.digits(item.pain),
        BnFormat.decimal(overall),
        extraText,
      ];
      for (int i = 0; i < vals.length; i++) {
        _drawText(
          canvas,
          vals[i],
          Offset(cx + 10, y + (i == 6 ? 12 : 24)),
          colWidths[i] - 20,
          fontSize: i == 6 ? 17 : 19,
          color: i == 5 ? AppColors.forSeverity(overall) : AppColors.textPrimary,
          fontWeight: i == 5 || i == 0 ? FontWeight.w600 : FontWeight.w400,
          align: i >= 1 && i <= 5 ? TextAlign.center : TextAlign.left,
          maxLines: i == 6 ? 2 : 1,
        );
        cx += colWidths[i];
      }
      y += rowH;
    }

    _drawFooter(canvas);
    return _finishPage(recorder);
  }

  Future<Uint8List> _renderTriggersAndMedsPage(PdfReportRequest req) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    _drawPageBase(canvas);

    double y = _margin;
    _drawSubHeader(
      canvas,
      'ট্রিগার ডায়েরি ও ওষুধের সময়সূচি',
      'রিপোর্টের সহায়ক তথ্য',
      y,
    );
    y += 96;

    // Triggers section
    _drawText(
      canvas,
      'নথিভুক্ত ট্রিগারসমূহ (${BnFormat.digits(req.triggers.length)}টি)',
      Offset(_margin, y),
      _contentWidth,
      fontSize: 25,
      color: AppColors.primaryDark,
      fontWeight: FontWeight.w700,
    );
    y += 42;

    if (req.triggers.isEmpty) {
      _drawText(
        canvas,
        'এই সময়কালে কোনো ট্রিগার নথিভুক্ত নেই।',
        Offset(_margin, y),
        _contentWidth,
        fontSize: 20,
        color: AppColors.textSecondary,
      );
      y += 44;
    } else {
      for (final t in req.triggers.take(10)) {
        if (y + 70 > _footerTop - 250) break;
        _drawRoundedCard(
          canvas,
          Rect.fromLTWH(_margin, y, _contentWidth, 62),
          fill: Colors.white,
        );
        _drawText(
          canvas,
          '${BnFormat.dateShort(BnFormat.parseIsoDate(t.date))} • ${t.triggerName} (${t.category})',
          Offset(_margin + 20, y + 14),
          _contentWidth - 220,
          fontSize: 20,
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
          maxLines: 1,
        );
        _drawText(
          canvas,
          'তীব্রতা: ${BnFormat.digits(t.flareIntensity)}/১০',
          Offset(_margin + _contentWidth - 190, y + 14),
          170,
          fontSize: 19,
          color: AppColors.forSeverity(t.flareIntensity.toDouble()),
          fontWeight: FontWeight.w600,
          align: TextAlign.right,
        );
        y += 72;
      }
    }

    y += 28;
    _drawText(
      canvas,
      'ওষুধ ও রিমাইন্ডার তালিকা (${BnFormat.digits(req.medications.length)}টি)',
      Offset(_margin, y),
      _contentWidth,
      fontSize: 25,
      color: AppColors.primaryDark,
      fontWeight: FontWeight.w700,
    );
    y += 42;

    if (req.medications.isEmpty) {
      _drawText(
        canvas,
        'কোনো ওষুধ সংরক্ষিত নেই।',
        Offset(_margin, y),
        _contentWidth,
        fontSize: 20,
        color: AppColors.textSecondary,
      );
    } else {
      for (final m in req.medications.take(10)) {
        if (y + 78 > _footerTop) break;
        _drawRoundedCard(
          canvas,
          Rect.fromLTWH(_margin, y, _contentWidth, 70),
          fill: m.isActive ? AppColors.primarySoft : AppColors.background,
        );
        final statusText = m.isActive ? 'সক্রিয়' : 'বিরতিতে';
        _drawText(
          canvas,
          '${m.name} (${m.type})',
          Offset(_margin + 20, y + 10),
          _contentWidth - 180,
          fontSize: 21,
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
          maxLines: 1,
        );
        _drawText(
          canvas,
          statusText,
          Offset(_margin + _contentWidth - 140, y + 12),
          120,
          fontSize: 18,
          color: m.isActive ? AppColors.severityLow : AppColors.textMuted,
          fontWeight: FontWeight.w600,
          align: TextAlign.right,
        );
        _drawText(
          canvas,
          'মাত্রা: ${m.dosage.isEmpty ? "উল্লেখ নেই" : m.dosage} • সময়: ${BnFormat.time12(m.hour, m.minute)} • ${BnFormat.daysSummary(m.daysOfWeek)}',
          Offset(_margin + 20, y + 40),
          _contentWidth - 40,
          fontSize: 18,
          color: AppColors.textSecondary,
          maxLines: 1,
        );
        y += 80;
      }
    }

    _drawFooter(canvas);
    return _finishPage(recorder);
  }

  Future<Uint8List> _renderPhotoGridPage(
    List<ProgressPhoto> photos, {
    required String title,
    required String subtitle,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    _drawPageBase(canvas);

    double y = _margin;
    _drawSubHeader(canvas, title, subtitle, y);
    y += 104;

    const gap = 30.0;
    final cellW = (_contentWidth - gap) / 2;
    const cellH = 660.0;

    for (int i = 0; i < photos.length; i++) {
      final ph = photos[i];
      final col = i % 2;
      final row = i ~/ 2;
      final x = _margin + col * (cellW + gap);
      final cy = y + row * (cellH + gap);

      final cardRect = Rect.fromLTWH(x, cy, cellW, cellH);
      _drawRoundedCard(canvas, cardRect, fill: Colors.white);

      final imgRect = Rect.fromLTWH(x + 16, cy + 16, cellW - 32, cellH - 132);
      await _drawImageFileFit(canvas, ph.imagePath, imgRect);

      _drawText(
        canvas,
        '${BnFormat.dateFull(BnFormat.parseIsoDate(ph.date))} • ${ph.bodyArea}',
        Offset(x + 18, cy + cellH - 98),
        cellW - 36,
        fontSize: 20,
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w600,
        maxLines: 1,
      );
      _drawText(
        canvas,
        'তীব্রতা: ${BnFormat.digits(ph.severityScore)}/১০ (${BnFormat.severityLabel(ph.severityScore.toDouble())})',
        Offset(x + 18, cy + cellH - 66),
        cellW - 36,
        fontSize: 18,
        color: AppColors.forSeverity(ph.severityScore.toDouble()),
        fontWeight: FontWeight.w600,
        maxLines: 1,
      );
      if (ph.note.trim().isNotEmpty) {
        _drawText(
          canvas,
          ph.note.trim(),
          Offset(x + 18, cy + cellH - 36),
          cellW - 36,
          fontSize: 16,
          color: AppColors.textSecondary,
          maxLines: 1,
        );
      }
    }

    _drawFooter(canvas);
    return _finishPage(recorder);
  }

  Future<Uint8List> _renderPrescriptionPage(
    List<Prescription> prescriptions, {
    required int partIndex,
    required int totalParts,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    _drawPageBase(canvas);

    double y = _margin;
    _drawSubHeader(
      canvas,
      'প্রেসক্রিপশন ভল্ট',
      'অংশ ${BnFormat.digits(partIndex)} / ${BnFormat.digits(totalParts)}',
      y,
    );
    y += 104;

    const gap = 30.0;
    const cardH = 680.0;

    for (final rx in prescriptions) {
      final cardRect = Rect.fromLTWH(_margin, y, _contentWidth, cardH);
      _drawRoundedCard(canvas, cardRect, fill: Colors.white);

      _drawText(
        canvas,
        rx.title,
        Offset(_margin + 24, y + 18),
        _contentWidth - 48,
        fontSize: 24,
        color: AppColors.primaryDark,
        fontWeight: FontWeight.w700,
        maxLines: 1,
      );
      final metaParts = <String>[
        'চিকিৎসক: ${rx.doctorName}',
        if (rx.hospitalName.trim().isNotEmpty) rx.hospitalName.trim(),
        'তারিখ: ${BnFormat.dateFull(BnFormat.parseIsoDate(rx.visitDate))}',
      ];
      _drawText(
        canvas,
        metaParts.join(' • '),
        Offset(_margin + 24, y + 54),
        _contentWidth - 48,
        fontSize: 18,
        color: AppColors.textSecondary,
        maxLines: 1,
      );

      final imgRect =
          Rect.fromLTWH(_margin + 24, y + 92, _contentWidth - 48, cardH - 120);
      await _drawImageFileFit(canvas, rx.imagePath, imgRect);

      y += cardH + gap;
    }

    _drawFooter(canvas);
    return _finishPage(recorder);
  }

  void _drawPageBase(Canvas canvas) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, _pageWidth, _pageHeight),
      Paint()..color = Color(0xFFFAFBFB),
    );
  }

  void _drawSubHeader(Canvas canvas, String title, String subtitle, double y) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(_margin, y, _contentWidth, 72),
        Radius.circular(14),
      ),
      Paint()..color = AppColors.primaryLight,
    );
    _drawText(
      canvas,
      title,
      Offset(_margin + 24, y + 16),
      _contentWidth - 260,
      fontSize: 28,
      color: AppColors.primaryDark,
      fontWeight: FontWeight.w700,
    );
    _drawText(
      canvas,
      subtitle,
      Offset(_margin + _contentWidth - 230, y + 22),
      206,
      fontSize: 20,
      color: AppColors.primary,
      fontWeight: FontWeight.w600,
      align: TextAlign.right,
    );
  }

  void _drawRoundedCard(Canvas canvas, Rect rect, {required Color fill}) {
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(16));
    canvas.drawRRect(rr, Paint()..color = fill);
    canvas.drawRRect(
      rr,
      Paint()
        ..color = AppColors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  void _drawKpiCard(
    Canvas canvas,
    Rect rect,
    String label,
    String value,
    String caption,
    Color accentColor,
  ) {
    _drawRoundedCard(canvas, rect, fill: Colors.white);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(rect.left, rect.top, 8, rect.height),
        Radius.circular(4),
      ),
      Paint()..color = accentColor,
    );
    _drawText(
      canvas,
      label,
      Offset(rect.left + 20, rect.top + 16),
      rect.width - 30,
      fontSize: 19,
      color: AppColors.textSecondary,
      fontWeight: FontWeight.w500,
    );
    _drawText(
      canvas,
      value,
      Offset(rect.left + 20, rect.top + 46),
      rect.width - 30,
      fontSize: 32,
      color: accentColor,
      fontWeight: FontWeight.w700,
    );
    _drawText(
      canvas,
      caption,
      Offset(rect.left + 20, rect.top + 92),
      rect.width - 30,
      fontSize: 16,
      color: AppColors.textMuted,
      maxLines: 1,
    );
  }

  void _drawTrendChart(
    Canvas canvas,
    Rect rect,
    List<SymptomEntry> entries,
  ) {
    if (entries.length < 2) {
      _drawText(
        canvas,
        entries.isEmpty
            ? 'গ্রাফ দেখানোর জন্য পর্যাপ্ত লক্ষণের তথ্য নেই।'
            : 'গ্রাফ তৈরির জন্য কমপক্ষে ২ দিনের লক্ষণ এন্ট্রি প্রয়োজন।',
        Offset(rect.left, rect.center.dy - 16),
        rect.width,
        fontSize: 21,
        color: AppColors.textSecondary,
        align: TextAlign.center,
      );
      return;
    }

    final sorted = List<SymptomEntry>.from(entries)
      ..sort((a, b) => a.date.compareTo(b.date));
    final recent = sorted.length > 20 ? sorted.sublist(sorted.length - 20) : sorted;

    final chartLeft = rect.left + 44;
    final chartRight = rect.right - 16;
    final chartTop = rect.top + 14;
    final chartBottom = rect.bottom - 38;
    final chartW = chartRight - chartLeft;
    final chartH = chartBottom - chartTop;

    final gridPaint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1.2;

    for (int level in [0, 5, 10]) {
      final py = chartBottom - (level / 10.0) * chartH;
      canvas.drawLine(Offset(chartLeft, py), Offset(chartRight, py), gridPaint);
      _drawText(
        canvas,
        BnFormat.digits(level),
        Offset(rect.left, py - 12),
        34,
        fontSize: 17,
        color: AppColors.textMuted,
        align: TextAlign.right,
      );
    }

    final path = Path();
    final fillPath = Path();
    final points = <Offset>[];
    for (int i = 0; i < recent.length; i++) {
      final px = chartLeft + (i / (recent.length - 1)) * chartW;
      final py =
          chartBottom - (recent[i].overallSeverity.clamp(0.0, 10.0) / 10.0) * chartH;
      final pt = Offset(px, py);
      points.add(pt);
      if (i == 0) {
        path.moveTo(px, py);
        fillPath.moveTo(px, chartBottom);
        fillPath.lineTo(px, py);
      } else {
        path.lineTo(px, py);
        fillPath.lineTo(px, py);
      }
    }
    fillPath.lineTo(points.last.dx, chartBottom);
    fillPath.close();

    canvas.drawPath(
      fillPath,
      Paint()..color = AppColors.primary.withValues(alpha: 0.14),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    for (final pt in points) {
      canvas.drawCircle(pt, 6, Paint()..color = Colors.white);
      canvas.drawCircle(pt, 4.5, Paint()..color = AppColors.primary);
    }

    _drawText(
      canvas,
      BnFormat.dateShort(BnFormat.parseIsoDate(recent.first.date)),
      Offset(chartLeft, chartBottom + 10),
      130,
      fontSize: 17,
      color: AppColors.textSecondary,
    );
    _drawText(
      canvas,
      BnFormat.dateShort(BnFormat.parseIsoDate(recent.last.date)),
      Offset(chartRight - 130, chartBottom + 10),
      130,
      fontSize: 17,
      color: AppColors.textSecondary,
      align: TextAlign.right,
    );
  }

  void _drawFooter(Canvas canvas) {
    canvas.drawLine(
      Offset(_margin, _footerTop),
      Offset(_pageWidth - _margin, _footerTop),
      Paint()
        ..color = AppColors.border
        ..strokeWidth = 1.5,
    );
    _drawText(
      canvas,
      'সতর্কতা: এটি ব্যক্তিগত পর্যবেক্ষণ রিপোর্ট; পেশাদার চিকিৎসকের রোগ নির্ণয় বা প্রেসক্রিপশনের বিকল্প নয়।',
      Offset(_margin, _pageHeight - 54),
      _contentWidth - 200,
      fontSize: 17,
      color: AppColors.textMuted,
      maxLines: 1,
    );
  }

  Future<void> _drawImageFileFit(
    Canvas canvas,
    String filePath,
    Rect bounds,
  ) async {
    try {
      final bytes = await File(filePath).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 900);
      final frame = await codec.getNextFrame();
      final image = frame.image;

      canvas.save();
      canvas.clipRRect(RRect.fromRectAndRadius(bounds, Radius.circular(12)));
      canvas.drawRect(bounds, Paint()..color = Color(0xFFF0F3F2));

      final fitted = applyBoxFit(
        BoxFit.contain,
        Size(image.width.toDouble(), image.height.toDouble()),
        bounds.size,
      );
      final src = Alignment.center.inscribe(
        fitted.source,
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      );
      final dst = Alignment.center.inscribe(fitted.destination, bounds);
      canvas.drawImageRect(image, src, dst, Paint()..filterQuality = FilterQuality.high);
      canvas.restore();
      image.dispose();
    } catch (_) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(bounds, Radius.circular(12)),
        Paint()..color = AppColors.background,
      );
      _drawText(
        canvas,
        'ছবি পাওয়া যায়নি',
        Offset(bounds.left, bounds.center.dy - 14),
        bounds.width,
        fontSize: 20,
        color: AppColors.textMuted,
        align: TextAlign.center,
      );
    }
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset offset,
    double maxWidth, {
    double fontSize = 20,
    Color color = AppColors.textPrimary,
    FontWeight fontWeight = FontWeight.w400,
    TextAlign align = TextAlign.left,
    int? maxLines,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: fontSize,
          color: color,
          fontWeight: fontWeight,
          height: 1.32,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
      maxLines: maxLines,
      ellipsis: maxLines != null ? '…' : null,
    )..layout(minWidth: maxWidth, maxWidth: maxWidth);

    painter.paint(canvas, offset);
  }

  Future<Uint8List> _finishPage(ui.PictureRecorder recorder) async {
    final picture = recorder.endRecording();
    final image = await picture.toImage(_pageWidth.toInt(), _pageHeight.toInt());
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  }

  List<List<T>> _chunkList<T>(List<T> items, int chunkSize) {
    final chunks = <List<T>>[];
    for (int i = 0; i < items.length; i += chunkSize) {
      final end = (i + chunkSize < items.length) ? i + chunkSize : items.length;
      chunks.add(items.sublist(i, end));
    }
    return chunks;
  }
}
