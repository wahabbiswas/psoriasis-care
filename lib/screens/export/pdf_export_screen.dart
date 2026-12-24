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
        SnackBar(content: Text('পিডিএফ তৈরিতে সমস্যা হয়েছে। আবার চেষ্টা করুন।')),
      );
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<void> _sharePdf() async {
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
        text: 'সোরিয়াসিস সহায়িকা — ব্যক্তিগত স্বাস্থ্য রিপোর্ট (PDF)',
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('পিডিএফ শেয়ার করা যায়নি। আবার চেষ্টা করুন।')),
      );
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ranges = <int, String>{
      7: 'গত ৭ দিন',
      30: 'গত ৩০ দিন',
      90: 'গত ৩ মাস',
      0: 'সব তথ্য',
    };

    return Scaffold(
      appBar: AppBar(title: Text('পিডিএফ রিপোর্ট এক্সপোর্ট')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.picture_as_pdf_rounded,
                    color: AppColors.primary, size: 36),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'বাংলায় চিকিৎসকের উপযোগী রিপোর্ট',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'সঠিক বাংলা যুক্তাক্ষরসহ চার্ট, লক্ষণের সারণি, ট্রিগার, ওষুধ ও ছবি যুক্ত হয়ে A4 পিডিএফ তৈরি হবে।',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 18),
          Text(
            'সময়কাল নির্বাচন করুন',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 8),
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
          SizedBox(height: 18),
          TextField(
            controller: _patientController,
            decoration: InputDecoration(
              labelText: 'রোগীর নাম (ঐচ্ছিক)',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          SizedBox(height: 12),
          TextField(
            controller: _doctorController,
            decoration: InputDecoration(
              labelText: 'চিকিৎসকের নাম (ঐচ্ছিক)',
              prefixIcon: Icon(Icons.medical_services_outlined),
            ),
          ),
          SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: Text('অগ্রগতির ছবি যুক্ত করুন'),
                  subtitle: Text('সর্বোচ্চ ১২টি ছবি গ্রিড আকারে যুক্ত হবে'),
                  value: _includePhotos,
                  activeColor: AppColors.primary,
                  onChanged: (v) => setState(() => _includePhotos = v),
                ),
                Divider(height: 1),
                SwitchListTile(
                  title: Text('প্রেসক্রিপশন যুক্ত করুন'),
                  subtitle: Text('সর্বোচ্চ ৮টি প্রেসক্রিপশন যুক্ত হবে'),
                  value: _includePrescriptions,
                  activeColor: AppColors.primary,
                  onChanged: (v) => setState(() => _includePrescriptions = v),
                ),
              ],
            ),
          ),
          SizedBox(height: 22),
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
                        color: Colors.white,
                      ),
                    )
                  : Icon(Icons.visibility_outlined),
              label: Text(
                _generating
                    ? 'পিডিএফ তৈরি হচ্ছে...'
                    : 'পিডিএফ দেখুন ও প্রিন্ট / সেভ করুন',
              ),
            ),
          ),
          SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _generating ? null : _sharePdf,
              icon: Icon(Icons.share_outlined),
              label: Text('সরাসরি শেয়ার করুন (WhatsApp / Email)'),
            ),
          ),
          SizedBox(height: 18),
          const DisclaimerBanner(),
        ],
      ),
    );
  }
}
