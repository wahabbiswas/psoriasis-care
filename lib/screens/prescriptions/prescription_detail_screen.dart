import 'dart:io';

import 'package:flutter/material.dart';

import '../../models/prescription.dart';
import '../../services/database_helper.dart';
import '../../services/media_storage_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_strings.dart';
import '../../utils/bengali_format.dart';

class PrescriptionDetailScreen extends StatefulWidget {
  final Prescription prescription;

  const PrescriptionDetailScreen({super.key, required this.prescription});

  @override
  State<PrescriptionDetailScreen> createState() =>
      _PrescriptionDetailScreenState();
}

class _PrescriptionDetailScreenState extends State<PrescriptionDetailScreen> {
  late Prescription _rx;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _rx = widget.prescription;
  }

  Future<void> _edit() async {
    final titleCtrl = TextEditingController(text: _rx.title);
    final doctorCtrl = TextEditingController(text: _rx.doctorName);
    final hospitalCtrl = TextEditingController(text: _rx.hospitalName);
    final notesCtrl = TextEditingController(text: _rx.notes);
    DateTime? nextVisit = _rx.nextVisitDate == null
        ? null
        : BnFormat.parseIsoDate(_rx.nextVisitDate!);

    final updated = await showModalBottomSheet<Prescription>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              4,
              16,
              MediaQuery.of(ctx).viewInsets.bottom + 16,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ctx.tr(
                      'প্রেসক্রিপশন তথ্য সম্পাদনা',
                      'Edit Prescription Details',
                    ),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleCtrl,
                    decoration: InputDecoration(
                      labelText: ctx.tr('শিরোনাম *', 'Title *'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: doctorCtrl,
                    decoration: InputDecoration(
                      labelText: ctx.tr('চিকিৎসকের নাম *', 'Doctor name *'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: hospitalCtrl,
                    decoration: InputDecoration(
                      labelText: ctx.tr(
                        'হাসপাতাল / চেম্বার',
                        'Hospital / Clinic',
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final p = await showDatePicker(
                        context: ctx,
                        initialDate: nextVisit ??
                            DateTime.now().add(const Duration(days: 30)),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (p != null) setModal(() => nextVisit = p);
                    },
                    icon: const Icon(Icons.event_available_outlined, size: 17),
                    label: Text(
                      nextVisit == null
                          ? ctx.tr(
                              'পরবর্তী ভিজিট তারিখ নির্ধারণ',
                              'Set next visit date',
                            )
                          : ctx.tr(
                              'পরবর্তী ভিজিট: ${AppText.dateFull(nextVisit!, isEnglish: false)}',
                              'Next visit: ${AppText.dateFull(nextVisit!, isEnglish: true)}',
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: ctx.tr('নোট', 'Notes'),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        if (titleCtrl.text.trim().isEmpty ||
                            doctorCtrl.text.trim().isEmpty) {
                          return;
                        }
                        Navigator.of(ctx).pop(
                          _rx.copyWith(
                            title: titleCtrl.text.trim(),
                            doctorName: doctorCtrl.text.trim(),
                            hospitalName: hospitalCtrl.text.trim(),
                            nextVisitDate: nextVisit == null
                                ? null
                                : BnFormat.dateIso(nextVisit!),
                            clearNextVisit: nextVisit == null,
                            notes: notesCtrl.text.trim(),
                          ),
                        );
                      },
                      child: Text(ctx.tr('আপডেট করুন', 'Update')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    titleCtrl.dispose();
    doctorCtrl.dispose();
    hospitalCtrl.dispose();
    notesCtrl.dispose();

    if (updated != null) {
      await DatabaseHelper.instance.updatePrescription(updated);
      setState(() {
        _rx = updated;
        _changed = true;
      });
    }
  }

  Future<void> _delete() async {
    final p = context.palette;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          ctx.tr('প্রেসক্রিপশন মুছে ফেলবেন?', 'Delete prescription?'),
        ),
        content: Text(
          ctx.tr(
            '"${_rx.title}" স্থায়ীভাবে মুছে যাবে।',
            '"${_rx.title}" will be permanently deleted.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(ctx.tr('বাতিল', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              ctx.tr('মুছে ফেলুন', 'Delete'),
              style: TextStyle(color: p.danger),
            ),
          ),
        ],
      ),
    );
    if (confirm == true && _rx.id != null) {
      await DatabaseHelper.instance.deletePrescription(_rx.id!);
      await MediaStorageService.instance.deleteFileIfExists(_rx.imagePath);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_rx.title),
          actions: [
            IconButton(
              tooltip: context.tr('সম্পাদনা', 'Edit'),
              onPressed: _edit,
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: context.tr('মুছে ফেলুন', 'Delete'),
              onPressed: _delete,
              icon: Icon(Icons.delete_outline, color: p.danger),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                color: Colors.black,
                child: File(_rx.imagePath).existsSync()
                    ? InteractiveViewer(
                        minScale: 0.8,
                        maxScale: 5.0,
                        child: Image.file(
                          File(_rx.imagePath),
                          fit: BoxFit.contain,
                        ),
                      )
                    : Center(
                        child: Text(
                          context.tr(
                            'প্রেসক্রিপশনের ছবি পাওয়া যায়নি',
                            'Prescription image not found',
                          ),
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
              decoration: BoxDecoration(
                color: p.surface,
                border: Border(top: BorderSide(color: p.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _rx.doctorName,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: p.primaryDark,
                    ),
                  ),
                  if (_rx.hospitalName.trim().isNotEmpty)
                    Text(
                      _rx.hospitalName,
                      style: TextStyle(color: p.textSecondary),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    context.tr(
                      'ভিজিটের তারিখ: ${AppText.dateFull(BnFormat.parseIsoDate(_rx.visitDate), isEnglish: false)}',
                      'Visit date: ${AppText.dateFull(BnFormat.parseIsoDate(_rx.visitDate), isEnglish: true)}',
                    ),
                    style: TextStyle(fontSize: 13.5, color: p.textPrimary),
                  ),
                  if (_rx.nextVisitDate != null)
                    Text(
                      context.tr(
                        'পরবর্তী ভিজিট: ${AppText.dateFull(BnFormat.parseIsoDate(_rx.nextVisitDate!), isEnglish: false)}',
                        'Next visit: ${AppText.dateFull(BnFormat.parseIsoDate(_rx.nextVisitDate!), isEnglish: true)}',
                      ),
                      style: TextStyle(
                        fontSize: 13.5,
                        color: p.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (_rx.notes.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      _rx.notes,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
