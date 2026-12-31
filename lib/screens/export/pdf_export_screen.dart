import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/prescription.dart';
import '../../models/progress_photo.dart';
import '../../services/database_helper.dart';
import '../../services/pdf_export_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_strings.dart';
import '../../utils/bengali_format.dart';
import '../../widgets/disclaimer_banner.dart';

class PdfExportScreen extends StatefulWidget {
  const PdfExportScreen({super.key});

  @override
  State<PdfExportScreen> createState() => _PdfExportScreenState();
}

class _PdfExportScreenState extends State<PdfExportScreen> {
  int _rangeDays = 30; // 7, 30, 90, 0(all)
  bool _includePhotos = true;
  bool _includePrescriptions = true;
  bool _generating = false;

  late TextEditingController _patientController;
  late TextEditingController _doctorController;

  @override
  void initState() {
    super.initState();
    _patientController =
        TextEditingController(text: SettingsService.instance.userName);
    _doctorController =
        TextEditingController(text: SettingsService.instance.doctorName);
  }

  @override
  void dispose() {
    _patientController.dispose();
    _doctorController.dispose();
    super.dispose();
  }

  Future<PdfReportRequest> _buildRequest() async {
    final now = DateTime.now();
    final fromDate = _rangeDays == 0
        ? DateTime(2020, 1, 1)
        : now.subtract(Duration(days: _rangeDays - 1));
    final fromIso = _rangeDays == 0 ? null : BnFormat.dateIso(fromDate);
    final toIso = BnFormat.dateIso(now);

    final symptoms = await DatabaseHelper.instance
        .getSymptoms(fromDate: fromIso, toDate: toIso);
    final triggers = await DatabaseHelper.instance
        .getTriggers(fromDate: fromIso, toDate: toIso);
    final medications = await DatabaseHelper.instance.getMedications();
    final prescriptions = _includePrescriptions
        ? await DatabaseHelper.instance
            .getPrescriptions(fromDate: fromIso, toDate: toIso)
        : <Prescription>[];
    final photos = _includePhotos
        ? await DatabaseHelper.instance
            .getPhotos(fromDate: fromIso, toDate: toIso)
        : <ProgressPhoto>[];

    await SettingsService.instance.setUserName(_patientController.text);
    await SettingsService.instance.setDoctorName(_doctorController.text);

    return PdfReportRequest(
      patientName: _patientController.text.trim(),
      doctorName: _doctorController.text.trim(),
      fromDate: fromDate,
      toDate: now,
      symptoms: symptoms,
      triggers: triggers,
      medications: medications,
      prescriptions: prescriptions,
      photos: photos,
      includePhotos: _includePhotos,
      includePrescriptions: _includePrescriptions,
    );
  }

  Future<void> _previewAndPrint() async {
    final isEn = SettingsService.instance.isEnglish;
    setState(() => _generating = true);
    try {
      final req = await _buildRequest();
      final bytes = await PdfExportService.instance.generateReportPdf(req);
      if (!mounted) return;
      await Printing.layoutPdf(
        name: 'psoriasis_care_report_${BnFormat.dateIso(DateTime.now())}.pdf',
        onLayout: (_) async => bytes,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEn
                ? 'Could not generate PDF. Please try again.'
                : 'পিডিএফ তৈরিতে সমস্যা হয়েছে। আবার চেষ্টা করুন।',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<void> _sharePdf() async {
    final isEn = SettingsService.instance.isEnglish;
    setState(() => _generating = true);
    try {
      final req = await _buildRequest();
      final bytes = await PdfExportService.instance.generateReportPdf(req);
      final tempDir = await getTemporaryDirectory();
      final fileName =
          'psoriasis_care_report_${BnFormat.dateIso(DateTime.now())}.pdf';
      final filePath = p.join(tempDir.path, fileName);
      final file = File(filePath);
      await file.writeAsBytes(bytes, flush: true);

      if (!mounted) return;
      await Share.shareXFiles(
        [XFile(file.path)],
        text: isEn
            ? 'Psoriasis Care — Personal Health Report (PDF)'
            : 'সোরিয়াসিস সহায়িকা — ব্যক্তিগত স্বাস্থ্য রিপোর্ট (PDF)',
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEn
                ? 'Could not share PDF. Please try again.'
                : 'পিডিএফ শেয়ার করা যায়নি। আবার চেষ্টা করুন।',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isEn = context.isEnglish;
    final ranges = isEn
        ? const <int, String>{
            7: 'Last 7 days',
            30: 'Last 30 days',
            90: 'Last 3 months',
            0: 'All data',
          }
        : const <int, String>{
            7: 'গত ৭ দিন',
            30: 'গত ৩০ দিন',
            90: 'গত ৩ মাস',
            0: 'সব তথ্য',
          };

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('পিডিএফ রিপোর্ট এক্সপোর্ট', 'Export PDF Report')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.primarySoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: p.primary.withValues(alpha: 0.22),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.picture_as_pdf_rounded, color: p.primary, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(
                          'বাংলায় চিকিৎসকের উপযোগী রিপোর্ট',
                          'Doctor-ready Bengali PDF report',
                        ),
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: p.primaryDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.tr(
                          'সঠিক বাংলা যুক্তাক্ষরসহ চার্ট, লক্ষণের সারণি, ট্রিগার, ওষুধ ও ছবি যুক্ত হয়ে A4 পিডিএফ তৈরি হবে।',
                          'Generates an A4 Bengali PDF with symptom charts, tables, triggers, medications, and photos.',
                        ),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: p.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            context.tr('সময়কাল নির্বাচন করুন', 'Select date range'),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ranges.entries.map((e) {
              return ChoiceChip(
                label: Text(e.value),
                selected: _rangeDays == e.key,
                onSelected: (_) => setState(() => _rangeDays = e.key),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _patientController,
            decoration: InputDecoration(
              labelText: context.tr(
                'রোগীর নাম (ঐচ্ছিক)',
                'Patient name (optional)',
              ),
              prefixIcon: const Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _doctorController,
            decoration: InputDecoration(
              labelText: context.tr(
                'চিকিৎসকের নাম (ঐচ্ছিক)',
                'Doctor name (optional)',
              ),
              prefixIcon: const Icon(Icons.medical_services_outlined),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: Text(
                    context.tr('অগ্রগতির ছবি যুক্ত করুন', 'Include progress photos'),
                  ),
                  subtitle: Text(
                    context.tr(
                      'সর্বোচ্চ ১২টি ছবি গ্রিড আকারে যুক্ত হবে',
                      'Up to 12 photos arranged in a grid',
                    ),
                  ),
                  value: _includePhotos,
                  onChanged: (v) => setState(() => _includePhotos = v),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: Text(
                    context.tr('প্রেসক্রিপশন যুক্ত করুন', 'Include prescriptions'),
                  ),
                  subtitle: Text(
                    context.tr(
                      'সর্বোচ্চ ৮টি প্রেসক্রিপশন যুক্ত হবে',
                      'Up to 8 prescription images',
                    ),
                  ),
                  value: _includePrescriptions,
                  onChanged: (v) => setState(() => _includePrescriptions = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _generating ? null : _previewAndPrint,
              icon: _generating
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: p.onPrimary,
                      ),
                    )
                  : const Icon(Icons.visibility_outlined),
              label: Text(
                _generating
                    ? context.tr('পিডিএফ তৈরি হচ্ছে...', 'Generating PDF...')
                    : context.tr(
                        'পিডিএফ দেখুন ও প্রিন্ট / সেভ করুন',
                        'Preview & Print / Save PDF',
                      ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _generating ? null : _sharePdf,
              icon: const Icon(Icons.share_outlined),
              label: Text(
                context.tr(
                  'সরাসরি শেয়ার করুন (WhatsApp / Email)',
                  'Share directly (WhatsApp / Email)',
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          const DisclaimerBanner(),
        ],
      ),
    );
  }
}
