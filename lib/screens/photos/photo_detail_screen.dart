import 'dart:io';

import 'package:flutter/material.dart';

import '../../models/progress_photo.dart';
import '../../services/database_helper.dart';
import '../../services/media_storage_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_strings.dart';
import '../../utils/bengali_format.dart';
import '../../utils/constants.dart';
import '../../widgets/metric_slider.dart';
import '../../widgets/severity_badge.dart';

class PhotoDetailScreen extends StatefulWidget {
  final ProgressPhoto photo;

  const PhotoDetailScreen({super.key, required this.photo});

  @override
  State<PhotoDetailScreen> createState() => _PhotoDetailScreenState();
}

class _PhotoDetailScreenState extends State<PhotoDetailScreen> {
  late ProgressPhoto _photo;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _photo = widget.photo;
  }

  Future<void> _editMeta() async {
    String area = AppConstants.bodyAreas.contains(_photo.bodyArea)
        ? _photo.bodyArea
        : AppConstants.bodyAreas.first;
    int severity = _photo.severityScore;
    final noteCtrl = TextEditingController(text: _photo.note);

    final updated = await showModalBottomSheet<ProgressPhoto>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final isEn = ctx.isEnglish;
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                4,
                16,
                MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ctx.tr('তথ্য সম্পাদনা', 'Edit Details'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: area,
                    decoration: InputDecoration(
                      labelText: ctx.tr('শরীরের অংশ', 'Body area'),
                    ),
                    items: AppConstants.bodyAreas
                        .map(
                          (a) => DropdownMenuItem(
                            value: a,
                            child: Text(
                              AppText.bodyAreaLabel(a, isEnglish: isEn),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModal(() => area = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  MetricSlider(
                    label: ctx.tr('দাগের তীব্রতা', 'Plaque Severity'),
                    icon: Icons.analytics_outlined,
                    value: severity,
                    onChanged: (v) => setModal(() => severity = v),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: ctx.tr('নোট', 'Note'),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(ctx).pop(
                          _photo.copyWith(
                            bodyArea: area,
                            severityScore: severity,
                            note: noteCtrl.text.trim(),
                          ),
                        );
                      },
                      child: Text(ctx.tr('আপডেট করুন', 'Update')),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    noteCtrl.dispose();

    if (updated != null) {
      await DatabaseHelper.instance.updatePhoto(updated);
      setState(() {
        _photo = updated;
        _changed = true;
      });
    }
  }

  Future<void> _deletePhoto() async {
    final p = context.palette;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('ছবিটি মুছে ফেলবেন?', 'Delete photo?')),
        content: Text(
          ctx.tr(
            'ছবিটি স্থায়ীভাবে আপনার ফোন থেকে মুছে যাবে।',
            'This photo will be permanently deleted from your device.',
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
    if (confirm == true && _photo.id != null) {
      await DatabaseHelper.instance.deletePhoto(_photo.id!);
      await MediaStorageService.instance.deleteFileIfExists(_photo.imagePath);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isEn = context.isEnglish;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(AppText.bodyAreaLabel(_photo.bodyArea, isEnglish: isEn)),
          actions: [
            IconButton(
              tooltip: context.tr('সম্পাদনা', 'Edit'),
              onPressed: _editMeta,
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: context.tr('মুছে ফেলুন', 'Delete'),
              onPressed: _deletePhoto,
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
                child: File(_photo.imagePath).existsSync()
                    ? InteractiveViewer(
                        minScale: 0.8,
                        maxScale: 4.5,
                        child: Image.file(
                          File(_photo.imagePath),
                          fit: BoxFit.contain,
                        ),
                      )
                    : Center(
                        child: Text(
                          context.tr('ছবিটি পাওয়া যায়নি', 'Photo not found'),
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
              decoration: BoxDecoration(
                color: p.surface,
                border: Border(top: BorderSide(color: p.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          AppText.dateWithWeekday(
                            BnFormat.parseIsoDate(_photo.date),
                            isEnglish: isEn,
                          ),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                      SeverityBadge(score: _photo.severityScore.toDouble()),
                    ],
                  ),
                  if (_photo.note.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      _photo.note.trim(),
                      style: TextStyle(
                        fontSize: 14,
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
