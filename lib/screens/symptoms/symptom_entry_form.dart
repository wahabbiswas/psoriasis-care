import 'package:flutter/material.dart';

import '../../models/symptom_entry.dart';
import '../../services/database_helper.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_strings.dart';
import '../../utils/bengali_format.dart';
import '../../utils/constants.dart';
import '../../widgets/metric_slider.dart';
import '../../widgets/severity_badge.dart';

class SymptomEntryFormScreen extends StatefulWidget {
  final SymptomEntry? entry;

  const SymptomEntryFormScreen({super.key, this.entry});

  @override
  State<SymptomEntryFormScreen> createState() => _SymptomEntryFormScreenState();
}

class _SymptomEntryFormScreenState extends State<SymptomEntryFormScreen> {
  late DateTime _selectedDate;
  late int _itch;
  late int _redness;
  late int _scaling;
  late int _pain;
  late int _sleepQuality;
  late int _stressLevel;
  late Set<String> _affectedAreas;
  late TextEditingController _notesController;
  bool _saving = false;

  bool get _isEditing => widget.entry != null;

  @override
  void initState() {
    super.initState();
    final e = widget.entry;
    _selectedDate = e != null ? BnFormat.parseIsoDate(e.date) : DateTime.now();
    _itch = e?.itch ?? 3;
    _redness = e?.redness ?? 3;
    _scaling = e?.scaling ?? 3;
    _pain = e?.pain ?? 1;
    _sleepQuality = e?.sleepQuality ?? 7;
    _stressLevel = e?.stressLevel ?? 3;
    _affectedAreas = Set<String>.from(e?.affectedAreas ?? []);
    _notesController = TextEditingController(text: e?.notes ?? '');
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  double get _overall => (_itch + _redness + _scaling + _pain) / 4.0;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _save() async {
    final isEn = SettingsService.instance.isEnglish;
    setState(() => _saving = true);
    try {
      final entry = SymptomEntry(
        id: widget.entry?.id,
        date: BnFormat.dateIso(_selectedDate),
        itch: _itch,
        redness: _redness,
        scaling: _scaling,
        pain: _pain,
        sleepQuality: _sleepQuality,
        stressLevel: _stressLevel,
        affectedAreas: _affectedAreas.toList(),
        notes: _notesController.text.trim(),
        createdAt: widget.entry?.createdAt ?? DateTime.now(),
      );

      if (_isEditing) {
        await DatabaseHelper.instance.updateSymptom(entry);
      } else {
        await DatabaseHelper.instance.insertSymptom(entry);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? (isEn
                    ? 'Symptom entry updated.'
                    : 'লক্ষণের তথ্য আপডেট করা হয়েছে।')
                : (isEn
                    ? 'Symptoms saved successfully.'
                    : 'আজকের লক্ষণ সফলভাবে সংরক্ষিত হয়েছে।'),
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
              ? context.tr('লক্ষণ সম্পাদনা', 'Edit Symptoms')
              : context.tr('নতুন লক্ষণ লগ', 'New Symptom Log'),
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
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: p.primarySoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.primary.withValues(alpha: 0.22)),
            ),
            child: Row(
              children: [
                Text(
                  context.tr('সামগ্রিক তীব্রতা স্কোর', 'Overall Severity Score'),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: p.primaryDark,
                  ),
                ),
                const Spacer(),
                SeverityBadge(score: _overall),
              ],
            ),
          ),
          const SizedBox(height: 14),
          MetricSlider(
            label: context.tr('চুলকানি', 'Itch'),
            helperText: context.tr(
              '০ = একেবারেই নেই, ১০ = অসহনীয় চুলকানি',
              '0 = None, 10 = Severe / unbearable itch',
            ),
            icon: Icons.waves_outlined,
            value: _itch,
            onChanged: (v) => setState(() => _itch = v),
          ),
          const SizedBox(height: 10),
          MetricSlider(
            label: context.tr('লালচে ভাব ও প্রদাহ', 'Redness & Inflammation'),
            helperText: context.tr(
              'দাগের লালচে রঙ ও ফোলাভাব',
              'Redness and swelling of plaques',
            ),
            icon: Icons.flare_outlined,
            value: _redness,
            onChanged: (v) => setState(() => _redness = v),
          ),
          const SizedBox(height: 10),
          MetricSlider(
            label: context.tr('আঁশ ওঠা / শুষ্কতা', 'Scaling / Dryness'),
            helperText: context.tr(
              'ত্বকের খোসা বা সাদা আঁশ ওঠার পরিমাণ',
              'Amount of flaking or silvery scales',
            ),
            icon: Icons.layers_outlined,
            value: _scaling,
            onChanged: (v) => setState(() => _scaling = v),
          ),
          const SizedBox(height: 10),
          MetricSlider(
            label: context.tr('ব্যথা / জ্বালাপোড়া', 'Pain / Burning'),
            helperText: context.tr(
              'ত্বক ফেটে যাওয়া বা গিঁটের ব্যথা',
              'Skin cracking, soreness, or joint pain',
            ),
            icon: Icons.healing_outlined,
            value: _pain,
            onChanged: (v) => setState(() => _pain = v),
          ),
          const SizedBox(height: 10),
          MetricSlider(
            label: context.tr('ঘুমের মান', 'Sleep Quality'),
            helperText: context.tr(
              '০ = খুব খারাপ ঘুম, ১০ = খুব ভালো ঘুম',
              '0 = Very poor sleep, 10 = Restful sleep',
            ),
            icon: Icons.bedtime_outlined,
            value: _sleepQuality,
            invertColor: true,
            onChanged: (v) => setState(() => _sleepQuality = v),
          ),
          const SizedBox(height: 10),
          MetricSlider(
            label: context.tr('মানসিক চাপ', 'Stress Level'),
            helperText: context.tr(
              '০ = একদম চাপ নেই, ১০ = অতিরিক্ত চাপ',
              '0 = No stress, 10 = Extreme stress',
            ),
            icon: Icons.psychology_outlined,
            value: _stressLevel,
            onChanged: (v) => setState(() => _stressLevel = v),
          ),
          const SizedBox(height: 18),
          Text(
            context.tr('আক্রান্ত স্থান নির্বাচন করুন', 'Select Affected Areas'),
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: AppConstants.bodyAreas.map((area) {
              final selected = _affectedAreas.contains(area);
              return FilterChip(
                label: Text(AppText.bodyAreaLabel(area, isEnglish: isEn)),
                selected: selected,
                onSelected: (val) {
                  setState(() {
                    if (val) {
                      _affectedAreas.add(area);
                    } else {
                      _affectedAreas.remove(area);
                    }
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _notesController,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: context.tr('অতিরিক্ত নোট (ঐচ্ছিক)', 'Notes (Optional)'),
              hintText: context.tr(
                'যেমন: আজ নতুন ময়েশ্চারাইজার ব্যবহার করেছি বা শীত বেশি ছিল...',
                'e.g., Tried a new moisturizer or weather was very dry...',
              ),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: p.onPrimary,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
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
