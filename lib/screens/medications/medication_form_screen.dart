import 'package:flutter/material.dart';

import '../../models/medication.dart';
import '../../services/database_helper.dart';
import '../../services/notification_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_strings.dart';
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
    final isEn = SettingsService.instance.isEnglish;
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEn
                ? 'Please enter a medication name.'
                : 'অনুগ্রহ করে ওষুধের নাম লিখুন।',
          ),
        ),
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
          content: Text(
            _isActive
                ? (isEn
                    ? 'Medication and offline reminder saved.'
                    : 'ওষুধ ও অফলাইন রিমাইন্ডার সংরক্ষিত হয়েছে।')
                : (isEn
                    ? 'Medication saved.'
                    : 'ওষুধের তথ্য সংরক্ষিত হয়েছে।'),
          ),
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
    final isEn = context.isEnglish;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing
              ? context.tr('ওষুধ সম্পাদনা', 'Edit Medication')
              : context.tr('নতুন ওষুধ যোগ করুন', 'Add Medication'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          TextField(
            controller: _nameController,
            decoration: InputDecoration(
              labelText: context.tr('ওষুধ / মলমের নাম *', 'Medication / Ointment *'),
              hintText: context.tr(
                'যেমন: ক্যালসিপোট্রায়ল মলম, ময়েশ্চারাইজার',
                'e.g., Calcipotriol ointment, moisturizer',
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            context.tr('ধরন', 'Type'),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: AppConstants.medicationTypes.map((t) {
              return ChoiceChip(
                label: Text(AppText.medTypeLabel(t, isEnglish: isEn)),
                selected: _type == t,
                onSelected: (_) => setState(() => _type = t),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _dosageController,
            decoration: InputDecoration(
              labelText: context.tr(
                'মাত্রা / ব্যবহারবিধি (ঐচ্ছিক)',
                'Dosage / Directions (optional)',
              ),
              hintText: context.tr(
                'যেমন: আক্রান্ত স্থানে পাতলা প্রলেপ, ১টি ট্যাবলেট',
                'e.g., Thin layer on affected area, 1 tablet',
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: Icon(Icons.alarm_outlined, color: p.primary),
              title: Text(context.tr('রিমাইন্ডারের সময়', 'Reminder Time')),
              subtitle: Text(
                AppText.time12(_time.hour, _time.minute, isEnglish: isEn),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: p.primaryDark,
                ),
              ),
              trailing: TextButton(
                onPressed: _pickTime,
                child: Text(context.tr('সময় পরিবর্তন', 'Change time')),
              ),
              onTap: _pickTime,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr(
                    'কোন দিনগুলোতে রিমাইন্ডার চাই',
                    'Repeat on days',
                  ),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton(
                onPressed: () =>
                    setState(() => _daysOfWeek = {1, 2, 3, 4, 5, 6, 7}),
                child: Text(context.tr('প্রতিদিন', 'Every day')),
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
                label: Text(AppText.weekdayShort(weekday, isEnglish: isEn)),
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
          const SizedBox(height: 14),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              context.tr('রিমাইন্ডার চালু রাখুন', 'Enable reminder'),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              context.tr(
                'নির্ধারিত সময়ে ফোনে অফলাইন নোটিফিকেশন আসবে',
                'Sends an offline notification at the scheduled time',
              ),
            ),
            value: _isActive,
            onChanged: (v) => setState(() => _isActive = v),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _notesController,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: context.tr(
                'চিকিৎসকের নির্দেশনা / নোট (ঐচ্ছিক)',
                'Doctor instructions / notes (optional)',
              ),
              hintText: context.tr(
                'যেমন: গোসলের পর লাগাতে হবে, খাবারের পর...',
                'e.g., Apply after shower, take after meals...',
              ),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.save_outlined),
              label: Text(
                _isEditing
                    ? context.tr('আপডেট সংরক্ষণ করুন', 'Save Changes')
                    : context.tr('সংরক্ষণ করুন', 'Save'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
