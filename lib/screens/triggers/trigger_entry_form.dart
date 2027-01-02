import 'package:flutter/material.dart';

import '../../models/trigger_entry.dart';
import '../../services/database_helper.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_strings.dart';
import '../../utils/bengali_format.dart';
import '../../utils/constants.dart';
import '../../widgets/metric_slider.dart';

class TriggerEntryFormScreen extends StatefulWidget {
  final TriggerEntry? entry;

  const TriggerEntryFormScreen({super.key, this.entry});

  @override
  State<TriggerEntryFormScreen> createState() => _TriggerEntryFormScreenState();
}

class _TriggerEntryFormScreenState extends State<TriggerEntryFormScreen> {
  late DateTime _selectedDate;
  late String _category;
  late TextEditingController _triggerController;
  late TextEditingController _durationController;
  late TextEditingController _notesController;
  late int _flareIntensity;
  bool _saving = false;

  bool get _isEditing => widget.entry != null;

  @override
  void initState() {
    super.initState();
    final e = widget.entry;
    _selectedDate = e != null ? BnFormat.parseIsoDate(e.date) : DateTime.now();
    _category =
        (e != null && AppConstants.triggerCategories.containsKey(e.category))
            ? e.category
            : AppConstants.triggerCategories.keys.first;
    _triggerController = TextEditingController(text: e?.triggerName ?? '');
    _durationController = TextEditingController(
      text: (e != null && e.durationHours > 0) ? e.durationHours.toString() : '',
    );
    _notesController = TextEditingController(text: e?.notes ?? '');
    _flareIntensity = e?.flareIntensity ?? 5;
  }

  @override
  void dispose() {
    _triggerController.dispose();
    _durationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _save() async {
    final isEn = SettingsService.instance.isEnglish;
    final name = _triggerController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEn
                ? 'Please enter or select a trigger name.'
                : 'অনুগ্রহ করে ট্রিগারের নাম লিখুন বা বেছে নিন।',
          ),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final duration = int.tryParse(_durationController.text.trim()) ?? 0;
      final entry = TriggerEntry(
        id: widget.entry?.id,
        date: BnFormat.dateIso(_selectedDate),
        category: _category,
        triggerName: name,
        flareIntensity: _flareIntensity,
        durationHours: duration < 0 ? 0 : duration,
        notes: _notesController.text.trim(),
        createdAt: widget.entry?.createdAt ?? DateTime.now(),
      );

      if (_isEditing) {
        await DatabaseHelper.instance.updateTrigger(entry);
      } else {
        await DatabaseHelper.instance.insertTrigger(entry);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isEn = context.isEnglish;
    final suggestions = AppConstants.triggerCategories[_category] ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing
              ? context.tr('ট্রিগার সম্পাদনা', 'Edit Trigger')
              : context.tr('নতুন ট্রিগার যোগ করুন', 'Add Trigger'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Card(
            child: ListTile(
              leading: Icon(Icons.calendar_today_outlined, color: p.primary),
              title: Text(context.tr('তারিখ', 'Date')),
              subtitle: Text(
                AppText.dateWithWeekday(_selectedDate, isEnglish: isEn),
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
              trailing: TextButton(
                onPressed: _pickDate,
                child: Text(context.tr('পরিবর্তন', 'Change')),
              ),
              onTap: _pickDate,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            context.tr('ট্রিগারের ধরন', 'Trigger Category'),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: AppConstants.triggerCategories.keys.map((cat) {
              return ChoiceChip(
                label: Text(AppText.triggerCategoryLabel(cat, isEnglish: isEn)),
                selected: _category == cat,
                onSelected: (_) => setState(() => _category = cat),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Text(
            context.tr('দ্রুত নির্বাচন', 'Quick Select'),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: p.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: suggestions.map((item) {
              return ActionChip(
                label: Text(item),
                onPressed: () {
                  setState(() => _triggerController.text = item);
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _triggerController,
            decoration: InputDecoration(
              labelText: context.tr('ট্রিগারের নাম *', 'Trigger name *'),
              hintText: context.tr(
                'যেমন: রাত জাগা, অতিরিক্ত গরম, ভাজাপোড়া খাবার',
                'e.g., Late sleep, extreme heat, fried food',
              ),
            ),
          ),
          const SizedBox(height: 14),
          MetricSlider(
            label: context.tr('ফ্লেয়ার-আপের তীব্রতা', 'Flare-up Intensity'),
            helperText: context.tr(
              'এই কারণে লক্ষণ কতটা বেড়েছে',
              'How strongly symptoms flared from this trigger',
            ),
            icon: Icons.bolt_outlined,
            value: _flareIntensity,
            onChanged: (v) => setState(() => _flareIntensity = v == 0 ? 1 : v),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _durationController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: context.tr(
                'কত ঘণ্টা স্থায়ী ছিল (ঐচ্ছিক)',
                'Duration in hours (optional)',
              ),
              hintText: context.tr('যেমন: 6', 'e.g., 6'),
              suffixText: context.tr('ঘণ্টা', 'hrs'),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _notesController,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: context.tr(
                'বিস্তারিত নোট (ঐচ্ছিক)',
                'Details / notes (optional)',
              ),
              hintText: context.tr(
                'কোন অংশে সমস্যা বেড়েছে বা কীভাবে আরাম পেলেন...',
                'Which area flared or what helped relieve it...',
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
