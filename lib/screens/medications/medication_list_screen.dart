import 'package:flutter/material.dart';

import '../../models/medication.dart';
import '../../services/database_helper.dart';
import '../../services/notification_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_strings.dart';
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
    final p = context.palette;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('ওষুধ মুছে ফেলবেন?', 'Delete medication?')),
        content: Text(
          ctx.tr(
            '"${med.name}" ও এর রিমাইন্ডার স্থায়ীভাবে মুছে যাবে।',
            '"${med.name}" and its reminder will be permanently deleted.',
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
    if (confirm == true && med.id != null) {
      await NotificationService.instance.cancelMedicationReminder(med.id!);
      await DatabaseHelper.instance.deleteMedication(med.id!);
      await _load();
      widget.onDataChanged?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isEn = context.isEnglish;
    final globalEnabled = SettingsService.instance.notificationsEnabled;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('ওষুধের রিমাইন্ডার', 'Medication Reminders')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_alarm_outlined),
        label: Text(context.tr('নতুন রিমাইন্ডার', 'Add Reminder')),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: p.primary))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              children: [
                if (!globalEnabled)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.accentLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: p.accent.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.notifications_off_outlined, color: p.accent),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            context.tr(
                              'সব নোটিফিকেশন বন্ধ করা আছে। "আরও" মেনু থেকে আবার চালু করতে পারবেন।',
                              'All notifications are turned off. You can re-enable them in the More tab.',
                            ),
                            style: TextStyle(
                              fontSize: 13,
                              color: p.accentText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_medications.isEmpty)
                  EmptyStateCard(
                    icon: Icons.medication_outlined,
                    title: context.tr(
                      'কোনো ওষুধ যোগ করা হয়নি',
                      'No medications added yet',
                    ),
                    subtitle: context.tr(
                      'মলম, শ্যাম্পু, ময়েশ্চারাইজার বা ট্যাবলেট নেওয়ার সঠিক সময় মনে রাখতে অফলাইন রিমাইন্ডার সেট করুন।',
                      'Set offline reminders for ointments, shampoos, moisturizers, or tablets.',
                    ),
                    actionLabel: context.tr('ওষুধ যোগ করুন', 'Add medication'),
                    onAction: () => _openForm(),
                  )
                else
                  ..._medications
                      .map((med) => _buildMedicationCard(p, med, isEn)),
              ],
            ),
    );
  }

  Widget _buildMedicationCard(AppPalette p, Medication med, bool isEn) {
    final typeLabel = AppText.medTypeLabel(med.type, isEnglish: isEn);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openForm(med: med),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: med.isActive ? p.primaryLight : p.background,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.medication_outlined,
                    color: med.isActive ? p.primaryDark : p.textMuted,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        med.name,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: med.isActive ? p.textPrimary : p.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$typeLabel${med.dosage.isEmpty ? "" : " • ${med.dosage}"}',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: p.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _infoTag(
                            p,
                            Icons.access_time,
                            AppText.time12(med.hour, med.minute, isEnglish: isEn),
                          ),
                          _infoTag(
                            p,
                            Icons.repeat,
                            AppText.daysSummary(med.daysOfWeek, isEnglish: isEn),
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
                      onChanged: (v) => _toggleActive(med, v),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: context.tr('মুছে ফেলুন', 'Delete'),
                      icon: Icon(Icons.delete_outline,
                          size: 19, color: p.textMuted),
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

  Widget _infoTag(AppPalette p, IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: p.primarySoft,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: p.primaryDark),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              color: p.primaryDark,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
