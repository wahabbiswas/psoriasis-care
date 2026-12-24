import 'package:flutter/material.dart';

import '../../models/symptom_entry.dart';
import '../../services/database_helper.dart';
import '../../theme/app_theme.dart';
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
          content: Text(_isEditing
              ? 'লক্ষণের তথ্য আপডেট করা হয়েছে।'
              : 'আজকের লক্ষণ সফলভাবে সংরক্ষিত হয়েছে।'),
        ),
      );
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'লক্ষণ সম্পাদনা' : 'নতুন লক্ষণ লগ'),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Card(
            child: ListTile(
              leading: Icon(Icons.calendar_today_outlined,
                  color: AppColors.primary),
              title: Text('তারিখ'),
              subtitle: Text(
                BnFormat.dateWithWeekday(_selectedDate),
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              trailing: TextButton(
                onPressed: _pickDate,
                child: Text('পরিবর্তন'),
              ),
              onTap: _pickDate,
            ),
          ),
          SizedBox(height: 12),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                Text(
                  'সামগ্রিক তীব্রতা স্কোর',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDark,
                  ),
                ),
                Spacer(),
                SeverityBadge(score: _overall),
              ],
            ),
          ),
          SizedBox(height: 14),
          MetricSlider(
            label: 'চুলকানি',
            helperText: '০ = একেবারেই নেই, ১০ = অসহনীয় চুলকানি',
            icon: Icons.waves_outlined,
            value: _itch,
            onChanged: (v) => setState(() => _itch = v),
          ),
          SizedBox(height: 10),
          MetricSlider(
            label: 'লালচে ভাব ও প্রদাহ',
            helperText: 'দাগের লালচে রঙ ও ফোলাভাব',
            icon: Icons.flare_outlined,
            value: _redness,
            onChanged: (v) => setState(() => _redness = v),
          ),
          SizedBox(height: 10),
          MetricSlider(
            label: 'আঁশ ওঠা / শুষ্কতা',
            helperText: 'ত্বকের খোসা বা সাদা আঁশ ওঠার পরিমাণ',
            icon: Icons.layers_outlined,
            value: _scaling,
            onChanged: (v) => setState(() => _scaling = v),
          ),
          SizedBox(height: 10),
          MetricSlider(
            label: 'ব্যথা / জ্বালাপোড়া',
            helperText: 'ত্বক ফেটে যাওয়া বা গিঁটের ব্যথা',
            icon: Icons.healing_outlined,
            value: _pain,
            onChanged: (v) => setState(() => _pain = v),
          ),
          SizedBox(height: 10),
          MetricSlider(
            label: 'ঘুমের মান',
            helperText: '০ = খুব খারাপ ঘুম, ১০ = খুব ভালো ঘুম',
            icon: Icons.bedtime_outlined,
            value: _sleepQuality,
            invertColor: true,
            onChanged: (v) => setState(() => _sleepQuality = v),
          ),
          SizedBox(height: 10),
          MetricSlider(
            label: 'মানসিক চাপ',
            helperText: '০ = একদম চাপ নেই, ১০ = অতিরিক্ত চাপ',
            icon: Icons.psychology_outlined,
            value: _stressLevel,
            onChanged: (v) => setState(() => _stressLevel = v),
          ),
          SizedBox(height: 18),
          Text(
            'আক্রান্ত স্থান নির্বাচন করুন',
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: AppConstants.bodyAreas.map((area) {
              final selected = _affectedAreas.contains(area);
              return FilterChip(
                label: Text(area),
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
          SizedBox(height: 18),
          TextField(
            controller: _notesController,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'অতিরিক্ত নোট (ঐচ্ছিক)',
              hintText: 'যেমন: আজ নতুন ময়েশ্চারাইজার ব্যবহার করেছি বা শীত বেশি ছিল...',
              alignLabelWithHint: true,
            ),
          ),
          SizedBox(height: 22),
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
                        color: Colors.white,
                      ),
                    )
                  : Icon(Icons.save_outlined),
              label: Text(_isEditing ? 'আপডেট সংরক্ষণ করুন' : 'সংরক্ষণ করুন'),
            ),
          ),
        ],
      ),
    );
  }
}
