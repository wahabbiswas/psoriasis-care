import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/prescription.dart';
import '../../services/database_helper.dart';
import '../../services/media_storage_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/bengali_format.dart';
import '../../widgets/empty_state_card.dart';
import 'prescription_detail_screen.dart';

class PrescriptionVaultScreen extends StatefulWidget {
  const PrescriptionVaultScreen({super.key});

  @override
  State<PrescriptionVaultScreen> createState() =>
      _PrescriptionVaultScreenState();
}

class _PrescriptionVaultScreenState extends State<PrescriptionVaultScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _searchController = TextEditingController();
  List<Prescription> _allItems = [];
  bool _loading = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final rows = await DatabaseHelper.instance.getPrescriptions();
    if (!mounted) return;
    setState(() {
      _allItems = rows;
      _loading = false;
    });
  }

  List<Prescription> get _filteredItems {
    if (_query.isEmpty) return _allItems;
    final q = _query.toLowerCase();
    return _allItems.where((rx) {
      return rx.title.toLowerCase().contains(q) ||
          rx.doctorName.toLowerCase().contains(q) ||
          rx.hospitalName.toLowerCase().contains(q) ||
          rx.notes.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _addPrescription() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final p = ctx.palette;
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'নতুন প্রেসক্রিপশন সংরক্ষণ',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                SizedBox(height: 12),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: p.primaryLight,
                    child:
                        Icon(Icons.camera_alt_outlined, color: p.primaryDark),
                  ),
                  title: Text('ক্যামেরা দিয়ে ছবি তুলুন'),
                  onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
                ),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: p.infoBg,
                    child: Icon(Icons.photo_library_outlined, color: p.info),
                  ),
                  title: Text('গ্যালারি থেকে নির্বাচন করুন'),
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
        maxWidth: 1800,
        imageQuality: 88,
      );
      if (picked == null || !mounted) return;

      final savedPath = await MediaStorageService.instance.saveImagePermanently(
        picked.path,
        subfolder: 'prescriptions',
      );
      if (!mounted) return;

      final created = await _showCreateFormSheet(savedPath);
      if (created != null) {
        await DatabaseHelper.instance.insertPrescription(created);
        await _load();
      } else {
        await MediaStorageService.instance.deleteFileIfExists(savedPath);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('ছবি নেওয়া যায়নি। অনুমতি সেটিংস পরীক্ষা করুন।'),
        ),
      );
    }
  }

  Future<Prescription?> _showCreateFormSheet(String imagePath) async {
    final titleCtrl = TextEditingController();
    final doctorCtrl = TextEditingController();
    final hospitalCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    DateTime visitDate = DateTime.now();
    DateTime? nextVisitDate;

    final result = await showModalBottomSheet<Prescription>(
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
                    'প্রেসক্রিপশনের বিবরণ',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 12),
                  TextField(
                    controller: titleCtrl,
                    decoration: InputDecoration(
                      labelText: 'শিরোনাম *',
                      hintText: 'যেমন: ফলো-আপ ভিজিট / শীতের প্রেসক্রিপশন',
                    ),
                  ),
                  SizedBox(height: 10),
                  TextField(
                    controller: doctorCtrl,
                    decoration: InputDecoration(
                      labelText: 'চিকিৎসকের নাম *',
                      hintText: 'যেমন: ডাঃ ...',
                    ),
                  ),
                  SizedBox(height: 10),
                  TextField(
                    controller: hospitalCtrl,
                    decoration: InputDecoration(
                      labelText: 'হাসপাতাল / চেম্বার (ঐচ্ছিক)',
                    ),
                  ),
                  SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final p = await showDatePicker(
                              context: ctx,
                              initialDate: visitDate,
                              firstDate: DateTime(2015),
                              lastDate: DateTime.now(),
                            );
                            if (p != null) setModal(() => visitDate = p);
                          },
                          icon: Icon(Icons.event_outlined, size: 16),
                          label: Text(
                            'তারিখ: ${BnFormat.dateShort(visitDate)}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final p = await showDatePicker(
                              context: ctx,
                              initialDate: nextVisitDate ??
                                  DateTime.now().add(Duration(days: 30)),
                              firstDate: DateTime.now(),
                              lastDate: DateTime(2035),
                            );
                            if (p != null) setModal(() => nextVisitDate = p);
                          },
                          icon: Icon(Icons.event_available_outlined, size: 16),
                          label: Text(
                            nextVisitDate == null
                                ? 'পরবর্তী ভিজিট'
                                : BnFormat.dateShort(nextVisitDate!),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'নোট / পরীক্ষা-নিরীক্ষা (ঐচ্ছিক)',
                    ),
                  ),
                  SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        final t = titleCtrl.text.trim();
                        final d = doctorCtrl.text.trim();
                        if (t.isEmpty || d.isEmpty) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              content:
                                  Text('শিরোনাম ও চিকিৎসকের নাম আবশ্যক।'),
                            ),
                          );
                          return;
                        }
                        Navigator.of(ctx).pop(
                          Prescription(
                            title: t,
                            doctorName: d,
                            hospitalName: hospitalCtrl.text.trim(),
                            visitDate: BnFormat.dateIso(visitDate),
                            nextVisitDate: nextVisitDate == null
                                ? null
                                : BnFormat.dateIso(nextVisitDate!),
                            imagePath: imagePath,
                            notes: notesCtrl.text.trim(),
                            createdAt: DateTime.now(),
                          ),
                        );
                      },
                      icon: Icon(Icons.save_outlined),
                      label: Text('ভল্টে সংরক্ষণ করুন'),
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
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final items = _filteredItems;

    return Scaffold(
      appBar: AppBar(title: Text('প্রেসক্রিপশন ভল্ট')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addPrescription,
        icon: Icon(Icons.add_photo_alternate_outlined),
        label: Text('প্রেসক্রিপশন যোগ'),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: p.primary))
          : ListView(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 90),
              children: [
                if (_allItems.isNotEmpty) ...[
                  TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _query = v.trim()),
                    decoration: InputDecoration(
                      hintText: 'চিকিৎসক বা শিরোনাম দিয়ে খুঁজুন...',
                      prefixIcon: Icon(Icons.search),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                              icon: Icon(Icons.clear),
                            )
                          : null,
                    ),
                  ),
                  SizedBox(height: 14),
                ],
                if (items.isEmpty)
                  EmptyStateCard(
                    icon: Icons.folder_shared_outlined,
                    title: 'কোনো প্রেসক্রিপশন সংরক্ষিত নেই',
                    subtitle:
                        'সব প্রেসক্রিপশন, টেস্ট রিপোর্ট ও ফলো-আপ তারিখ নিরাপদে অফলাইনে এখানে জমা রাখুন।',
                    actionLabel: 'প্রেসক্রিপশন যোগ করুন',
                    onAction: _addPrescription,
                  )
                else
                  ...items.map(_buildRxCard),
              ],
            ),
    );
  }

  Widget _buildRxCard(Prescription rx) {
    final p = context.palette;
    return Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () async {
            final changed = await Navigator.of(context).push<bool>(
              MaterialPageRoute(
                builder: (_) => PrescriptionDetailScreen(prescription: rx),
              ),
            );
            if (changed == true) await _load();
          },
          child: Padding(
            padding: EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 68,
                    height: 82,
                    child: File(rx.imagePath).existsSync()
                        ? Image.file(File(rx.imagePath), fit: BoxFit.cover)
                        : Container(
                            color: p.background,
                            child: Icon(Icons.description_outlined,
                                color: p.textMuted),
                          ),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rx.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        rx.doctorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: p.primaryDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (rx.hospitalName.trim().isNotEmpty)
                        Text(
                          rx.hospitalName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: p.textSecondary,
                          ),
                        ),
                      SizedBox(height: 5),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Text(
                            BnFormat.dateFull(
                                BnFormat.parseIsoDate(rx.visitDate)),
                            style: TextStyle(
                              fontSize: 12,
                              color: p.textMuted,
                            ),
                          ),
                          if (rx.nextVisitDate != null)
                            Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: p.accentLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'পরবর্তী: ${BnFormat.dateShort(BnFormat.parseIsoDate(rx.nextVisitDate!))}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: p.accentText,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: p.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
