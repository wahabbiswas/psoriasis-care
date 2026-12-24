import 'package:flutter/material.dart';

import '../../models/medication.dart';
import '../../services/database_helper.dart';
import '../../services/notification_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/bengali_format.dart';
import '../../widgets/empty_state_card.dart';
import 'medication_form_screen.dart';

class MedicationListScreen extends StatefulWidget {
  final VoidCallback? onDataChanged;

  const MedicationListScreen({super.key, this.onDataChanged});

  @override
  State<MedicationListScreen> createState() => _MedicationListScreenState();
}

class _MedicationListScreenState extends State<MedicationListScreen> {
  List<Medication> _medications = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await DatabaseHelper.instance.getMedications();
    if (!mounted) return;
    setState(() {
      _medications = rows;
      _loading = false;
    });
  }

  Future<void> _openForm({Medication? med}) async {
    await NotificationService.instance.requestPermissions();
    if (!mounted) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => MedicationFormScreen(medication: med)),
    );
    if (saved == true) {
      await _load();
      widget.onDataChanged?.call();
    }
  }

  Future<void> _toggleActive(Medication med, bool active) async {
    final updated = med.copyWith(isActive: active);
    await DatabaseHelper.instance.updateMedication(updated);
    if (active) {
      await NotificationService.instance.requestPermissions();
      await NotificationService.instance.scheduleMedicationReminder(updated);
    } else if (med.id != null) {
      await NotificationService.instance.cancelMedicationReminder(med.id!);
    }
    await _load();
    widget.onDataChanged?.call();
  }

  Future<void> _deleteMedication(Medication med) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('ওষুধ মুছে ফেলবেন?'),
        content: Text('"${med.name}" ও এর রিমাইন্ডার স্থায়ীভাবে মুছে যাবে।'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('বাতিল'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('মুছে ফেলুন', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (confirm == true && med.id != null) {
      await NotificationService.instance.cancelMedicationReminder(med.id!);
      await DatabaseHelper.instance.deleteMedication(med.id!);
      await _load();
      widget.onDataChanged?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final globalEnabled = SettingsService.instance.notificationsEnabled;

    return Scaffold(
      appBar: AppBar(
        title: Text('ওষুধের রিমাইন্ডার'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: Icon(Icons.add_alarm_outlined),
        label: Text('নতুন রিমাইন্ডার'),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 90),
              children: [
                if (!globalEnabled)
                  Container(
                    margin: EdgeInsets.only(bottom: 12),
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.accentLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.accent.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.notifications_off_outlined,
                            color: AppColors.accent),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'সব নোটিফিকেশন বন্ধ করা আছে। "আরও" মেনু থেকে আবার চালু করতে পারবেন।',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF6B4810),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_medications.isEmpty)
                  EmptyStateCard(
                    icon: Icons.medication_outlined,
                    title: 'কোনো ওষুধ যোগ করা হয়নি',
                    subtitle:
                        'মলম, শ্যাম্পু, ময়েশ্চারাইজার বা ট্যাবলেট নেওয়ার সঠিক সময় মনে রাখতে অফলাইন রিমাইন্ডার সেট করুন।',
                    actionLabel: 'ওষুধ যোগ করুন',
                    onAction: () => _openForm(),
                  )
                else
                  ..._medications.map(_buildMedicationCard),
              ],
            ),
    );
  }

  Widget _buildMedicationCard(Medication med) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openForm(med: med),
          child: Padding(
            padding: EdgeInsets.fromLTRB(14, 12, 8, 12),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: med.isActive
                        ? AppColors.primaryLight
                        : AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.medication_outlined,
                    color: med.isActive
                        ? AppColors.primaryDark
                        : AppColors.textMuted,
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        med.name,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: med.isActive
                              ? AppColors.textPrimary
                              : AppColors.textMuted,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        '${med.type}${med.dosage.isEmpty ? "" : " • ${med.dosage}"}',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      SizedBox(height: 5),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _infoTag(
                            Icons.access_time,
                            BnFormat.time12(med.hour, med.minute),
                          ),
                          _infoTag(
                            Icons.repeat,
                            BnFormat.daysSummary(med.daysOfWeek),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch(
                      value: med.isActive,
                      activeColor: AppColors.primary,
                      onChanged: (v) => _toggleActive(med, v),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'মুছে ফেলুন',
                      icon: Icon(Icons.delete_outline,
                          size: 19, color: AppColors.textMuted),
                      onPressed: () => _deleteMedication(med),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoTag(IconData icon, String label) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.primaryDark),
          SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
