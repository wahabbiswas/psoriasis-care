import 'package:flutter/material.dart';

import '../../models/medication.dart';
import '../../services/database_helper.dart';
import '../../services/notification_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/bengali_format.dart';
import '../../utils/constants.dart';

class MedicationFormScreen extends StatefulWidget {
  final Medication? medication;

  const MedicationFormScreen({super.key, this.medication});

  @override
  State<MedicationFormScreen> createState() => _MedicationFormScreenState();
}

class _MedicationFormScreenState extends State<MedicationFormScreen> {
  late TextEditingController _nameController;
  late TextEditingController _dosageController;
  late TextEditingController _notesController;
  late String _type;
  late TimeOfDay _time;
  late Set<int> _daysOfWeek; // 1=Mon..7=Sun
  late bool _isActive;
  bool _saving = false;

  bool get _isEditing => widget.medication != null;

  @override
  void initState() {
    super.initState();
    final m = widget.medication;
    _nameController = TextEditingController(text: m?.name ?? '');
    _dosageController = TextEditingController(text: m?.dosage ?? '');
    _notesController = TextEditingController(text: m?.notes ?? '');
    _type = (m != null && AppConstants.medicationTypes.contains(m.type))
        ? m.type
        : AppConstants.medicationTypes.first;
    _time = m != null
        ? TimeOfDay(hour: m.hour, minute: m.minute)
        : const TimeOfDay(hour: 21, minute: 0);
    _daysOfWeek = m == null || m.isDaily
        ? {1, 2, 3, 4, 5, 6, 7}
        : Set<int>.from(m.daysOfWeek);
    _isActive = m?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('অনুগ্রহ করে ওষুধের নাম লিখুন।')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final daysList = _daysOfWeek.isEmpty
          ? [1, 2, 3, 4, 5, 6, 7]
          : (_daysOfWeek.toList()..sort());

      var med = Medication(
        id: widget.medication?.id,
        name: name,
        type: _type,
        dosage: _dosageController.text.trim(),
        hour: _time.hour,
        minute: _time.minute,
        daysOfWeek: daysList,
        isActive: _isActive,
        notes: _notesController.text.trim(),
        createdAt: widget.medication?.createdAt ?? DateTime.now(),
      );

      if (_isEditing) {
        await DatabaseHelper.instance.updateMedication(med);
      } else {
        final newId = await DatabaseHelper.instance.insertMedication(med);
        med = med.copyWith(id: newId);
      }

      await NotificationService.instance.scheduleMedicationReminder(med);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isActive
              ? 'ওষুধ ও অফলাইন রিমাইন্ডার সংরক্ষিত হয়েছে।'
              : 'ওষুধের তথ্য সংরক্ষিত হয়েছে।'),
        ),
      );
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'ওষুধ সম্পাদনা' : 'নতুন ওষুধ যোগ করুন'),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          TextField(
            controller: _nameController,
            decoration: InputDecoration(
              labelText: 'ওষুধ / মলমের নাম *',
              hintText: 'যেমন: ক্যালসিপোট্রায়ল মলম, ময়েশ্চারাইজার',
            ),
          ),
          SizedBox(height: 16),
          Text(
            'ধরন',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: AppConstants.medicationTypes.map((t) {
              return ChoiceChip(
                label: Text(t),
                selected: _type == t,
                onSelected: (_) => setState(() => _type = t),
              );
            }).toList(),
          ),
          SizedBox(height: 16),
          TextField(
            controller: _dosageController,
            decoration: InputDecoration(
              labelText: 'মাত্রা / ব্যবহারবিধি (ঐচ্ছিক)',
              hintText: 'যেমন: আক্রান্ত স্থানে পাতলা প্রলেপ, ১টি ট্যাবলেট',
            ),
          ),
          SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: Icon(Icons.alarm_outlined, color: p.primary),
              title: Text('রিমাইন্ডারের সময়'),
              subtitle: Text(
                BnFormat.time12(_time.hour, _time.minute),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: p.primaryDark,
                ),
              ),
              trailing: TextButton(
                onPressed: _pickTime,
                child: Text('সময় পরিবর্তন'),
              ),
              onTap: _pickTime,
            ),
          ),
          SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  'কোন দিনগুলোতে রিমাইন্ডার চাই',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ),
              TextButton(
                onPressed: () =>
                    setState(() => _daysOfWeek = {1, 2, 3, 4, 5, 6, 7}),
                child: Text('প্রতিদিন'),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(7, (idx) {
              final weekday = idx + 1;
              final selected = _daysOfWeek.contains(weekday);
              return FilterChip(
                label: Text(BnFormat.weekdayShort(weekday)),
                selected: selected,
                onSelected: (v) {
                  setState(() {
                    if (v) {
                      _daysOfWeek.add(weekday);
                    } else if (_daysOfWeek.length > 1) {
                      _daysOfWeek.remove(weekday);
                    }
                  });
                },
              );
            }),
          ),
          SizedBox(height: 14),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'রিমাইন্ডার চালু রাখুন',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text('নির্ধারিত সময়ে ফোনে অফলাইন নোটিফিকেশন আসবে'),
            value: _isActive,
            onChanged: (v) => setState(() => _isActive = v),
          ),
          SizedBox(height: 8),
          TextField(
            controller: _notesController,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'চিকিৎসকের নির্দেশনা / নোট (ঐচ্ছিক)',
              hintText: 'যেমন: গোসলের পর লাগাতে হবে, খাবারের পর...',
              alignLabelWithHint: true,
            ),
          ),
          SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _save,
              icon: Icon(Icons.save_outlined),
              label: Text(_isEditing ? 'আপডেট সংরক্ষণ করুন' : 'সংরক্ষণ করুন'),
            ),
          ),
        ],
      ),
    );
  }
}
