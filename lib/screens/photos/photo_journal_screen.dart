import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/progress_photo.dart';
import '../../services/database_helper.dart';
import '../../services/media_storage_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_strings.dart';
import '../../utils/bengali_format.dart';
import '../../utils/constants.dart';
import '../../widgets/empty_state_card.dart';
import '../../widgets/metric_slider.dart';
import '../../widgets/severity_badge.dart';
import 'photo_detail_screen.dart';

class PhotoJournalScreen extends StatefulWidget {
  final VoidCallback? onDataChanged;

  const PhotoJournalScreen({super.key, this.onDataChanged});

  @override
  State<PhotoJournalScreen> createState() => _PhotoJournalScreenState();
}

class _PhotoJournalScreenState extends State<PhotoJournalScreen> {
  final ImagePicker _picker = ImagePicker();
  List<ProgressPhoto> _allPhotos = [];
  String _selectedArea = 'সব';
  bool _loading = true;
  bool _compareMode = false;
  final List<ProgressPhoto> _selectedForCompare = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await DatabaseHelper.instance.getPhotos();
    if (!mounted) return;
    setState(() {
      _allPhotos = rows;
      _loading = false;
      _selectedForCompare.removeWhere(
        (sel) => !rows.any((r) => r.id == sel.id),
      );
    });
  }

  List<ProgressPhoto> get _filteredPhotos {
    if (_selectedArea == 'সব') return _allPhotos;
    return _allPhotos.where((p) => p.bodyArea == _selectedArea).toList();
  }

  Future<void> _addPhotoFlow() async {
    final isEn = SettingsService.instance.isEnglish;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final p = ctx.palette;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  ctx.tr('অগ্রগতির ছবি যোগ করুন', 'Add Progress Photo'),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: p.primaryLight,
                    child: Icon(Icons.camera_alt_outlined, color: p.primaryDark),
                  ),
                  title: Text(ctx.tr('ক্যামেরা দিয়ে ছবি তুলুন', 'Take a photo')),
                  onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
                ),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: p.infoBg,
                    child: Icon(Icons.photo_library_outlined, color: p.info),
                  ),
                  title: Text(
                    ctx.tr(
                      'গ্যালারি থেকে নির্বাচন করুন',
                      'Choose from gallery',
                    ),
                  ),
                  onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (source == null) return;

    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;

      final savedPath = await MediaStorageService.instance.saveImagePermanently(
        picked.path,
        subfolder: 'progress_photos',
      );
      if (!mounted) return;

      final created = await _showMetadataDialog(savedPath);
      if (created != null) {
        await DatabaseHelper.instance.insertPhoto(created);
        await _load();
        widget.onDataChanged?.call();
      } else {
        await MediaStorageService.instance.deleteFileIfExists(savedPath);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEn
                ? 'Could not select photo. Please check camera/storage permission.'
                : 'ছবি নির্বাচন করা যায়নি। ক্যামেরা বা স্টোরেজ অনুমতি পরীক্ষা করুন।',
          ),
        ),
      );
    }
  }

  Future<ProgressPhoto?> _showMetadataDialog(String imagePath) async {
    String bodyArea = AppConstants.bodyAreas.first;
    int severity = 4;
    DateTime date = DateTime.now();
    final noteController = TextEditingController();

    final result = await showModalBottomSheet<ProgressPhoto>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final isEn = ctx.isEnglish;
          return SafeArea(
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
                      ctx.tr('ছবির তথ্য সংরক্ষণ', 'Save Photo Details'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.file(
                        File(imagePath),
                        height: 180,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: bodyArea,
                            decoration: InputDecoration(
                              labelText: ctx.tr('শরীরের অংশ', 'Body area'),
                            ),
                            items: AppConstants.bodyAreas
                                .map((a) => DropdownMenuItem(
                                      value: a,
                                      child: Text(
                                        AppText.bodyAreaLabel(
                                          a,
                                          isEnglish: isEn,
                                        ),
                                      ),
                                    ))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setModalState(() => bodyArea = v);
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final p = await showDatePicker(
                              context: ctx,
                              initialDate: date,
                              firstDate: DateTime(2020),
                              lastDate: DateTime.now(),
                            );
                            if (p != null) setModalState(() => date = p);
                          },
                          icon: const Icon(Icons.calendar_today_outlined, size: 16),
                          label: Text(AppText.dateShort(date, isEnglish: isEn)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    MetricSlider(
                      label: ctx.tr('দাগের তীব্রতা', 'Plaque Severity'),
                      icon: Icons.analytics_outlined,
                      value: severity,
                      onChanged: (v) => setModalState(() => severity = v),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: noteController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: ctx.tr('নোট (ঐচ্ছিক)', 'Note (optional)'),
                        hintText: ctx.tr(
                          'যেমন: মলম ব্যবহারের ৭ দিন পর...',
                          'e.g., 7 days after starting ointment...',
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(ctx).pop(
                            ProgressPhoto(
                              date: BnFormat.dateIso(date),
                              imagePath: imagePath,
                              bodyArea: bodyArea,
                              severityScore: severity,
                              note: noteController.text.trim(),
                              createdAt: DateTime.now(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.save_outlined),
                        label: Text(ctx.tr('সংরক্ষণ করুন', 'Save')),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    noteController.dispose();
    return result;
  }

  void _toggleCompareSelection(ProgressPhoto photo) {
    setState(() {
      final exists = _selectedForCompare.any((p) => p.id == photo.id);
      if (exists) {
        _selectedForCompare.removeWhere((p) => p.id == photo.id);
      } else if (_selectedForCompare.length < 2) {
        _selectedForCompare.add(photo);
      } else {
        _selectedForCompare[1] = photo;
      }
    });
  }

  void _showCompareDialog() {
    if (_selectedForCompare.length != 2) return;
    final ordered = List<ProgressPhoto>.from(_selectedForCompare)
      ..sort((a, b) => a.date.compareTo(b.date));
    final before = ordered[0];
    final after = ordered[1];

    showDialog<void>(
      context: context,
      builder: (ctx) {
        final isEn = ctx.isEnglish;
        return Dialog(
          insetPadding: const EdgeInsets.all(14),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        ctx.tr('আগে ও পরের তুলনা', 'Before & After'),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _compareColumn(
                        ctx.palette,
                        ctx.tr('আগে', 'Before'),
                        before,
                        isEn,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _compareColumn(
                        ctx.palette,
                        ctx.tr('পরে', 'After'),
                        after,
                        isEn,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _compareColumn(
    AppPalette p,
    String tag,
    ProgressPhoto photo,
    bool isEn,
  ) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: p.primaryLight,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '$tag • ${AppText.dateShort(BnFormat.parseIsoDate(photo.date), isEnglish: isEn)}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: p.primaryDark,
            ),
          ),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AspectRatio(
            aspectRatio: 3 / 4,
            child: File(photo.imagePath).existsSync()
                ? Image.file(File(photo.imagePath), fit: BoxFit.cover)
                : Container(
                    color: p.background,
                    child: Icon(Icons.broken_image_outlined, color: p.textMuted),
                  ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          AppText.bodyAreaLabel(photo.bodyArea, isEnglish: isEn),
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: p.textPrimary,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 3),
        SeverityBadge(score: photo.severityScore.toDouble()),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isEn = context.isEnglish;
    final photos = _filteredPhotos;
    final usedAreas = <String>{
      'সব',
      ..._allPhotos.map((ph) => ph.bodyArea),
    }.toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('ছবি অগ্রগতি জার্নাল', 'Photo Progress Journal')),
        actions: [
          if (_allPhotos.length >= 2)
            TextButton.icon(
              onPressed: () {
                setState(() {
                  _compareMode = !_compareMode;
                  if (!_compareMode) _selectedForCompare.clear();
                });
              },
              icon: Icon(
                _compareMode ? Icons.close : Icons.compare_outlined,
                size: 18,
              ),
              label: Text(
                _compareMode
                    ? context.tr('বাতিল', 'Cancel')
                    : context.tr('তুলনা', 'Compare'),
              ),
            ),
        ],
      ),
      floatingActionButton: _compareMode
          ? (_selectedForCompare.length == 2
              ? FloatingActionButton.extended(
                  onPressed: _showCompareDialog,
                  icon: const Icon(Icons.compare_rounded),
                  label: Text(
                    context.tr('২টি ছবি তুলনা করুন', 'Compare 2 Photos'),
                  ),
                )
              : null)
          : FloatingActionButton.extended(
              onPressed: _addPhotoFlow,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: Text(context.tr('ছবি যোগ করুন', 'Add Photo')),
            ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: p.primary))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              children: [
                if (_compareMode)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.primarySoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: p.primary.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Text(
                      context.tr(
                        'পাশাপাশি তুলনা করতে যেকোনো ২টি ছবি নির্বাচন করুন (${AppText.digits(_selectedForCompare.length, isEnglish: false)}/২ নির্বাচিত)।',
                        'Select any 2 photos to compare side by side (${_selectedForCompare.length}/2 selected).',
                      ),
                      style: TextStyle(
                        color: p.primaryDark,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                if (_allPhotos.isNotEmpty) ...[
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: usedAreas.map((area) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(
                              AppText.bodyAreaLabel(area, isEnglish: isEn),
                            ),
                            selected: _selectedArea == area,
                            onSelected: (_) =>
                                setState(() => _selectedArea = area),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (photos.isEmpty)
                  EmptyStateCard(
                    icon: Icons.photo_camera_outlined,
                    title: context.tr(
                      'এখনো কোনো ছবি সংরক্ষিত নেই',
                      'No photos saved yet',
                    ),
                    subtitle: context.tr(
                      'একই আলোয় ও দূরত্ব থেকে ত্বকের ছবি তুলে রাখুন। সব ছবি সম্পূর্ণ গোপনীয়ভাবে শুধু আপনার ফোনেই থাকবে।',
                      'Take photos in consistent lighting and distance. All photos remain private on your device.',
                    ),
                    actionLabel:
                        context.tr('প্রথম ছবি যোগ করুন', 'Add first photo'),
                    onAction: _addPhotoFlow,
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 0.78,
                    ),
                    itemCount: photos.length,
                    itemBuilder: (context, index) {
                      final photo = photos[index];
                      final isSelected =
                          _selectedForCompare.any((ph) => ph.id == photo.id);
                      return _buildPhotoCard(p, photo, isSelected, isEn);
                    },
                  ),
              ],
            ),
    );
  }

  Widget _buildPhotoCard(
    AppPalette p,
    ProgressPhoto photo,
    bool isSelected,
    bool isEn,
  ) {
    return GestureDetector(
      onTap: () async {
        if (_compareMode) {
          _toggleCompareSelection(photo);
          return;
        }
        final changed = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => PhotoDetailScreen(photo: photo),
          ),
        );
        if (changed == true) {
          await _load();
          widget.onDataChanged?.call();
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? p.primary : p.border,
            width: isSelected ? 2.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  File(photo.imagePath).existsSync()
                      ? Image.file(File(photo.imagePath), fit: BoxFit.cover)
                      : Container(
                          color: p.background,
                          child: Icon(Icons.broken_image_outlined,
                              color: p.textMuted),
                        ),
                  if (isSelected)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: CircleAvatar(
                        radius: 13,
                        backgroundColor: p.primary,
                        child: Icon(Icons.check, color: p.onPrimary, size: 16),
                      ),
                    ),
                  Positioned(
                    left: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.66),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        AppText.dateShort(
                          BnFormat.parseIsoDate(photo.date),
                          isEnglish: isEn,
                        ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppText.bodyAreaLabel(photo.bodyArea, isEnglish: isEn),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: p.forSeverity(photo.severityScore.toDouble()),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        isEn
                            ? 'Severity ${photo.severityScore}/10'
                            : 'তীব্রতা ${AppText.digits(photo.severityScore, isEnglish: false)}/১০',
                        style: TextStyle(
                          fontSize: 12,
                          color: p.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
