import 'package:flutter/material.dart';

import '../../services/database_helper.dart';
import '../../services/notification_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/constants.dart';
import '../disclaimer_screen.dart';
import '../export/pdf_export_screen.dart';
import '../guide/care_guide_screen.dart';
import '../prescriptions/prescription_vault_screen.dart';
import '../triggers/trigger_diary_screen.dart';

class MoreScreen extends StatefulWidget {
  final VoidCallback? onDataChanged;

  const MoreScreen({super.key, this.onDataChanged});

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  Future<void> _editProfile() async {
    final nameCtrl =
        TextEditingController(text: SettingsService.instance.userName);
    final doctorCtrl =
        TextEditingController(text: SettingsService.instance.doctorName);
    final phoneCtrl =
        TextEditingController(text: SettingsService.instance.doctorPhone);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('ব্যক্তিগত তথ্য'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(labelText: 'আপনার নাম'),
              ),
              SizedBox(height: 10),
              TextField(
                controller: doctorCtrl,
                decoration: InputDecoration(labelText: 'নিয়মিত চিকিৎসকের নাম'),
              ),
              SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(labelText: 'চিকিৎসকের ফোন / সিরিয়াল'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('বাতিল'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('সংরক্ষণ'),
          ),
        ],
      ),
    );

    if (saved == true) {
      await SettingsService.instance.setUserName(nameCtrl.text);
      await SettingsService.instance.setDoctorName(doctorCtrl.text);
      await SettingsService.instance.setDoctorPhone(phoneCtrl.text);
      if (mounted) setState(() {});
      widget.onDataChanged?.call();
    }

    nameCtrl.dispose();
    doctorCtrl.dispose();
    phoneCtrl.dispose();
  }

  Future<void> _toggleNotifications(bool enabled) async {
    await SettingsService.instance.setNotificationsEnabled(enabled);
    final meds = await DatabaseHelper.instance.getMedications();
    if (enabled) {
      await NotificationService.instance.requestPermissions();
      await NotificationService.instance.rescheduleAll(meds);
    } else {
      await NotificationService.instance.cancelAllReminders();
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final userName = SettingsService.instance.userName;
    final doctorName = SettingsService.instance.doctorName;
    final notifEnabled = SettingsService.instance.notificationsEnabled;

    return Scaffold(
      appBar: AppBar(title: Text('আরও সেবা ও সেটিংস')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 30),
        children: [
          Card(
            child: ListTile(
              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.primaryLight,
                child: Icon(Icons.person_outline,
                    color: AppColors.primaryDark, size: 28),
              ),
              title: Text(
                userName.isEmpty ? 'আপনার নাম যোগ করুন' : userName,
                style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                doctorName.isEmpty
                    ? 'পিডিএফ রিপোর্টে দেখাতে চিকিৎসকের নামও লিখতে পারেন'
                    : 'চিকিৎসক: $doctorName',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              trailing: IconButton(
                icon: Icon(Icons.edit_outlined, color: AppColors.primary),
                onPressed: _editProfile,
              ),
              onTap: _editProfile,
            ),
          ),
          SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                _menuTile(
                  icon: Icons.bolt_outlined,
                  iconBg: AppColors.severityModerateBg,
                  iconColor: AppColors.severityModerate,
                  title: 'ট্রিগার ডায়েরি',
                  subtitle: 'ফ্লেয়ার-আপের কারণ ও বিশ্লেষণ',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const TriggerDiaryScreen()),
                  ),
                ),
                Divider(height: 1),
                _menuTile(
                  icon: Icons.folder_shared_outlined,
                  iconBg: AppColors.infoBg,
                  iconColor: AppColors.info,
                  title: 'প্রেসক্রিপশন ভল্ট',
                  subtitle: 'সব প্রেসক্রিপশন ও পরবর্তী ভিজিট',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const PrescriptionVaultScreen(),
                    ),
                  ),
                ),
                Divider(height: 1),
                _menuTile(
                  icon: Icons.picture_as_pdf_outlined,
                  iconBg: AppColors.primaryLight,
                  iconColor: AppColors.primary,
                  title: 'পিডিএফ রিপোর্ট এক্সপোর্ট',
                  subtitle: 'চিকিৎসককে দেখানোর জন্য বাংলা PDF',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const PdfExportScreen()),
                  ),
                ),
                Divider(height: 1),
                _menuTile(
                  icon: Icons.menu_book_outlined,
                  iconBg: AppColors.severityLowBg,
                  iconColor: AppColors.severityLow,
                  title: 'সোরিয়াসিস যত্ন নির্দেশিকা',
                  subtitle: 'দৈনন্দিন ত্বকের যত্ন ও সতর্কতামূলক তথ্য',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CareGuideScreen()),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(Icons.notifications_active_outlined,
                      color: AppColors.primary),
                  title: Text(
                    'ওষুধের নোটিফিকেশন',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('সব অফলাইন রিমাইন্ডার চালু/বন্ধ করুন'),
                  value: notifEnabled,
                  activeColor: AppColors.primary,
                  onChanged: _toggleNotifications,
                ),
                Divider(height: 1),
                _menuTile(
                  icon: Icons.verified_user_outlined,
                  iconBg: AppColors.accentLight,
                  iconColor: AppColors.accent,
                  title: 'চিকিৎসাগত সতর্কবার্তা',
                  subtitle: 'গুরুত্বপূর্ণ ব্যবহার নির্দেশিকা ও সীমাবদ্ধতা',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const DisclaimerScreen(isGate: false),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16),
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.2),
              ),
            ),
            child: Column(
              children: [
                Icon(Icons.lock_outline, color: AppColors.primary, size: 26),
                SizedBox(height: 6),
                Text(
                  '${AppConstants.appNameBn} (${AppConstants.appNameEn})',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'সংস্করণ ${AppConstants.appVersion} • ১০০% অফলাইন ও ব্যক্তিগত',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'আপনার সব তথ্য SQLite ও Hive ডাটাবেসে শুধুমাত্র আপনার ডিভাইসেই সংরক্ষিত থাকে।',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuTile({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: iconBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Text(
        title,
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
      ),
      trailing: Icon(Icons.chevron_right, color: AppColors.textMuted),
      onTap: onTap,
    );
  }
}
