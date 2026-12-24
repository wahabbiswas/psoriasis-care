import 'package:flutter/material.dart';

import '../../services/database_helper.dart';
import '../../services/google_drive_backup_service.dart';
import '../../services/notification_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/bengali_format.dart';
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
  bool _cloudBusy = false;
  String _cloudStatusText = '';

  @override
  void initState() {
    super.initState();
    _restoreGoogleSessionSilently();
  }

  Future<void> _restoreGoogleSessionSilently() async {
    final account = await GoogleDriveBackupService.instance.trySilentSignIn();
    if (account != null && mounted) {
      setState(() {});
    }
  }

  String _formatSize(int bytes) {
    if (bytes <= 0) return '০ KB';
    final kb = bytes / 1024;
    if (kb < 1024) return '${BnFormat.decimal(kb, decimals: 0)} KB';
    final mb = kb / 1024;
    return '${BnFormat.decimal(mb, decimals: 2)} MB';
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    final p = context.palette;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: isError ? p.danger : p.tooltipBg,
        content: Text(
          message,
          style: TextStyle(color: isError ? Colors.white : p.tooltipText),
        ),
      ),
    );
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _cloudBusy = true;
      _cloudStatusText = 'Gmail অ্যাকাউন্ট সংযোগ হচ্ছে...';
    });
    try {
      final account = await GoogleDriveBackupService.instance.signIn();
      if (account != null) {
        if (SettingsService.instance.userName.isEmpty &&
            (account.displayName?.trim().isNotEmpty ?? false)) {
          await SettingsService.instance.setUserName(account.displayName!);
          widget.onDataChanged?.call();
        }
        _showSnack('সফলভাবে লগইন হয়েছে: ${account.email}');
      }
    } on DriveBackupException catch (e) {
      _showSnack(e.message, isError: true);
    } catch (_) {
      _showSnack('Gmail লগইন করা যায়নি। আবার চেষ্টা করুন।', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _cloudBusy = false;
          _cloudStatusText = '';
        });
      }
    }
  }

  Future<void> _signOutGoogle() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('লগআউট করবেন?'),
        content: Text(
          'লগআউট করলে আপনার ফোনের সংরক্ষিত কোনো তথ্য মুছবে না। অ্যাপ আগের মতোই অফলাইনে চলবে।',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('বাতিল'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('লগআউট'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await GoogleDriveBackupService.instance.signOut();
    if (mounted) setState(() {});
    _showSnack('Gmail অ্যাকাউন্ট থেকে লগআউট হয়েছে।');
  }

  Future<void> _backupNow() async {
    setState(() {
      _cloudBusy = true;
      _cloudStatusText = 'ছবি কম্প্রেস ও Google Drive-এ ব্যাকআপ হচ্ছে...';
    });
    try {
      final summary = await GoogleDriveBackupService.instance.backupNow();
      final skippedNote = summary.skippedImages > 0
          ? ' (${BnFormat.digits(summary.skippedImages)}টি অনুপস্থিত ছবি বাদ পড়েছে)'
          : '';
      _showSnack(
        'ব্যাকআপ সম্পন্ন (${_formatSize(summary.sizeBytes)}): '
        '${BnFormat.digits(summary.symptomsCount)} লক্ষণ, '
        '${BnFormat.digits(summary.triggersCount)} ট্রিগার, '
        '${BnFormat.digits(summary.medicationsCount)} ওষুধ, '
        '${BnFormat.digits(summary.photosCount)} ছবি ও '
        '${BnFormat.digits(summary.prescriptionsCount)} প্রেসক্রিপশন$skippedNote।',
      );
    } on DriveBackupException catch (e) {
      _showSnack(e.message, isError: true);
    } catch (e) {
      final msg = e.toString();
      final shortMsg = msg.length > 140 ? msg.substring(0, 140) : msg;
      _showSnack('ব্যাকআপ ত্রুটি: $shortMsg', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _cloudBusy = false;
          _cloudStatusText = '';
        });
      }
    }
  }

  Future<void> _restoreFromCloud() async {
    setState(() {
      _cloudBusy = true;
      _cloudStatusText = 'Google Drive-এ ব্যাকআপ খোঁজা হচ্ছে...';
    });

    RemoteBackupMeta? remote;
    try {
      remote = await GoogleDriveBackupService.instance.fetchRemoteBackupInfo();
    } on DriveBackupException catch (e) {
      if (mounted) {
        setState(() {
          _cloudBusy = false;
          _cloudStatusText = '';
        });
      }
      _showSnack(e.message, isError: true);
      return;
    } catch (_) {
      if (mounted) {
        setState(() {
          _cloudBusy = false;
          _cloudStatusText = '';
        });
      }
      _showSnack('ক্লাউড ব্যাকআপ পরীক্ষা করা যায়নি।', isError: true);
      return;
    }

    if (!mounted) return;
    setState(() {
      _cloudBusy = false;
      _cloudStatusText = '';
    });

    if (remote == null) {
      _showSnack('আপনার Google Drive-এ এখনো কোনো ব্যাকআপ পাওয়া যায়নি।',
          isError: true);
      return;
    }

    final backupMeta = remote;
    final timeLabel = backupMeta.modifiedTime != null
        ? '${BnFormat.dateFull(backupMeta.modifiedTime!)} (${BnFormat.time12(backupMeta.modifiedTime!.hour, backupMeta.modifiedTime!.minute)})'
        : 'অজানা সময়';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final dp = ctx.palette;
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.cloud_download_outlined, color: dp.primary),
              SizedBox(width: 8),
              Expanded(child: Text('ক্লাউড থেকে রিস্টোর করবেন?')),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: dp.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: dp.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.schedule, size: 16, color: dp.primaryDark),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'ব্যাকআপের সময়: $timeLabel',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: dp.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.storage_outlined,
                            size: 16, color: dp.primaryDark),
                        SizedBox(width: 6),
                        Text(
                          'ফাইলের আকার: ${_formatSize(backupMeta.sizeBytes)}',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: dp.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: 12),
              Text(
                'রিস্টোর করলে ফোনের বর্তমান লক্ষণ, ট্রিগার, ওষুধ, ছবি, প্রেসক্রিপশন ও প্রোফাইল তথ্য ক্লাউড ব্যাকআপ দিয়ে প্রতিস্থাপিত হবে।',
                style: TextStyle(
                  fontSize: 13.5,
                  color: dp.textSecondary,
                  height: 1.45,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text('বাতিল'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text('হ্যাঁ, রিস্টোর করুন'),
            ),
          ],
        );
      },
    );
    if (confirm != true) return;

    setState(() {
      _cloudBusy = true;
      _cloudStatusText = 'ক্লাউড থেকে তথ্য ও ছবি রিস্টোর হচ্ছে...';
    });

    try {
      final summary =
          await GoogleDriveBackupService.instance.restoreFromCloud();
      widget.onDataChanged?.call();
      _showSnack(
        'রিস্টোর সম্পন্ন: '
        '${BnFormat.digits(summary.symptomsCount)} লক্ষণ, '
        '${BnFormat.digits(summary.triggersCount)} ট্রিগার, '
        '${BnFormat.digits(summary.medicationsCount)} ওষুধ, '
        '${BnFormat.digits(summary.photosCount)} ছবি ও '
        '${BnFormat.digits(summary.prescriptionsCount)} প্রেসক্রিপশন।',
      );
    } on DriveBackupException catch (e) {
      _showSnack(e.message, isError: true);
    } catch (_) {
      _showSnack('ক্লাউড থেকে রিস্টোর ব্যর্থ হয়েছে। আবার চেষ্টা করুন।',
          isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _cloudBusy = false;
          _cloudStatusText = '';
        });
      }
    }
  }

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
    }
    await NotificationService.instance.rescheduleAll(meds);
    if (mounted) setState(() {});
  }

  Future<void> _toggleBackupReminder(bool enabled) async {
    await SettingsService.instance.setBackupReminderEnabled(enabled);
    if (enabled) {
      await NotificationService.instance.requestPermissions();
      await NotificationService.instance.scheduleBackupReminder(
        frequencyDays: SettingsService.instance.backupReminderFrequencyDays,
      );
      _showSnack('ব্যাকআপ রিমাইন্ডার চালু করা হয়েছে।');
    } else {
      await NotificationService.instance.cancelBackupReminder();
      _showSnack('ব্যাকআপ রিমাইন্ডার বন্ধ করা হয়েছে।');
    }
    if (mounted) setState(() {});
  }

  Future<void> _setBackupFrequency(int days) async {
    await SettingsService.instance.setBackupReminderFrequencyDays(days);
    if (SettingsService.instance.backupReminderEnabled) {
      await NotificationService.instance
          .scheduleBackupReminder(frequencyDays: days);
    }
    if (mounted) setState(() {});
  }

  Future<void> _changeThemeMode(ThemeMode mode) async {
    await SettingsService.instance.setThemeMode(mode);
    if (mounted) setState(() {});
  }

  void _showPrivacySheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        final p = ctx.palette;
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: p.primaryLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.privacy_tip_outlined,
                          color: p.primaryDark, size: 22),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'গোপনীয়তা ও ডেটা সুরক্ষা',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 14),
                _privacyPoint(
                  ctx,
                  Icons.phone_android_outlined,
                  'সম্পূর্ণ অফলাইন-ফার্স্ট সংরক্ষণ',
                  'আপনার লক্ষণ, ট্রিগার, ওষুধ, ছবি ও প্রেসক্রিপশন শুধুমাত্র আপনার ফোনের SQLite ও Hive ডাটাবেসে সংরক্ষিত থাকে।',
                ),
                _privacyPoint(
                  ctx,
                  Icons.cloud_done_outlined,
                  'ঐচ্ছিক গোপন Google Drive ব্যাকআপ',
                  'আপনি লগইন করলে কেবল আপনার নিজস্ব Google Drive (appDataFolder)-এ জিপ ব্যাকআপ রাখা হয়; অন্য কোনো অ্যাপ বা ব্যক্তি এটি দেখতে পারে না।',
                ),
                _privacyPoint(
                  ctx,
                  Icons.shield_outlined,
                  'কোনো তৃতীয় পক্ষের সার্ভার নেই',
                  'অ্যাপটি কোনো Firebase, বিজ্ঞাপন নেটওয়ার্ক বা আলাদা সার্ভারে আপনার ব্যক্তিগত স্বাস্থ্য তথ্য পাঠায় না।',
                ),
                _privacyPoint(
                  ctx,
                  Icons.logout_rounded,
                  'যেকোনো সময় সংযোগ বিচ্ছিন্ন',
                  'Gmail লগআউট করলেও আপনার ফোনের তথ্য অক্ষত থাকবে এবং অ্যাপ অফলাইনে কাজ করতে থাকবে।',
                ),
                SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text('বুঝেছি'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _privacyPoint(
    BuildContext context,
    IconData icon,
    String title,
    String body,
  ) {
    final p = context.palette;
    return Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: p.primary),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  body,
                  style: TextStyle(
                    fontSize: 13,
                    color: p.textSecondary,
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

  Widget _buildProfileAndCloudCard() {
    final p = context.palette;
    final userName = SettingsService.instance.userName;
    final doctorName = SettingsService.instance.doctorName;
    final driveService = GoogleDriveBackupService.instance;
    final signedIn = driveService.isSignedIn;
    final gName = driveService.displayName;
    final gEmail = driveService.email;
    final lastBackup = SettingsService.instance.lastBackupTime;
    final lastBackupSize = SettingsService.instance.lastBackupSizeBytes;

    final primaryDisplayName = gName.isNotEmpty
        ? gName
        : (userName.isNotEmpty ? userName : 'আপনার নাম যোগ করুন');

    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: p.primaryLight,
                  child: Icon(
                    signedIn ? Icons.account_circle : Icons.person_outline,
                    color: p.primaryDark,
                    size: 30,
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: _editProfile,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          primaryDisplayName,
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (signedIn && gEmail.isNotEmpty)
                          Text(
                            gEmail,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: p.primary,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        Text(
                          doctorName.isEmpty
                              ? 'পিডিএফ রিপোর্টের জন্য নাম/চিকিৎসকের তথ্য যোগ করুন'
                              : 'চিকিৎসক: $doctorName',
                          style: TextStyle(
                            fontSize: 12,
                            color: p.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'প্রোফাইল সম্পাদনা',
                  icon: Icon(Icons.edit_outlined, color: p.primary),
                  onPressed: _editProfile,
                ),
                if (signedIn)
                  IconButton(
                    tooltip: 'লগআউট',
                    icon: Icon(Icons.logout, color: p.textSecondary),
                    onPressed: _cloudBusy ? null : _signOutGoogle,
                  ),
              ],
            ),
            SizedBox(height: 14),
            Divider(height: 1),
            SizedBox(height: 14),
            Row(
              children: [
                Icon(Icons.cloud_done_outlined, size: 18, color: p.primaryDark),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'ঐচ্ছিক Google Drive ব্যাকআপ (appDataFolder)',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: p.primaryDark,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 4),
            Text(
              signedIn
                  ? (lastBackup != null
                      ? 'সর্বশেষ ব্যাকআপ: ${BnFormat.dateFull(lastBackup)}, ${BnFormat.time12(lastBackup.hour, lastBackup.minute)} (${_formatSize(lastBackupSize)})'
                      : 'এখনো কোনো ক্লাউড ব্যাকআপ নেওয়া হয়নি।')
                  : 'লগইন ছাড়াই অ্যাপ সম্পূর্ণ অফলাইনে কাজ করে। চাইলে নিজের Gmail দিয়ে বিনামূল্যে গোপন Google Drive ব্যাকআপ রাখতে পারেন।',
              style: TextStyle(
                fontSize: 12.5,
                color: p.textSecondary,
                height: 1.4,
              ),
            ),
            if (_cloudBusy) ...[
              SizedBox(height: 12),
              Row(
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: p.primary,
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _cloudStatusText,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: p.primaryDark,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            SizedBox(height: 12),
            if (!signedIn)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _cloudBusy ? null : _signInWithGoogle,
                  icon: Icon(Icons.login_rounded, size: 20),
                  label: Text('Gmail দিয়ে লগইন করুন'),
                ),
              )
            else
              Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _cloudBusy ? null : _backupNow,
                      icon: Icon(Icons.cloud_upload_outlined, size: 20),
                      label: Text('এখনই ব্যাকআপ নিন'),
                    ),
                  ),
                  SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _cloudBusy ? null : _restoreFromCloud,
                      icon: Icon(Icons.cloud_download_outlined, size: 20),
                      label: Text('ক্লাউড থেকে রিস্টোর করুন'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppearanceCard() {
    final p = context.palette;
    final currentMode = SettingsService.instance.themeMode;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.palette_outlined, color: p.primary, size: 20),
                SizedBox(width: 8),
                Text(
                  'অ্যাপিয়ারেন্স / থিম',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ],
            ),
            SizedBox(height: 4),
            Text(
              'আপনার পছন্দ অনুযায়ী অ্যাপের রঙের ধরন বেছে নিন',
              style: TextStyle(
                fontSize: 12.5,
                color: p.textSecondary,
              ),
            ),
            SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.system,
                    icon: Icon(Icons.brightness_auto_outlined, size: 18),
                    label: Text('সিস্টেম'),
                  ),
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.light,
                    icon: Icon(Icons.light_mode_outlined, size: 18),
                    label: Text('লাইট'),
                  ),
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.dark,
                    icon: Icon(Icons.dark_mode_outlined, size: 18),
                    label: Text('ডার্ক'),
                  ),
                ],
                selected: {currentMode},
                onSelectionChanged: (selection) {
                  if (selection.isNotEmpty) {
                    _changeThemeMode(selection.first);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final notifEnabled = SettingsService.instance.notificationsEnabled;
    final backupReminderEnabled = SettingsService.instance.backupReminderEnabled;
    final backupFreqDays = SettingsService.instance.backupReminderFrequencyDays;

    return Scaffold(
      appBar: AppBar(title: Text('আরও সেবা ও সেটিংস')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 30),
        children: [
          _buildProfileAndCloudCard(),
          SizedBox(height: 16),
          _buildAppearanceCard(),
          SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                _menuTile(
                  icon: Icons.bolt_outlined,
                  iconBg: p.severityModerateBg,
                  iconColor: p.severityModerate,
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
                  iconBg: p.infoBg,
                  iconColor: p.info,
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
                  iconBg: p.primaryLight,
                  iconColor: p.primary,
                  title: 'পিডিএফ রিপোর্ট এক্সপোর্ট',
                  subtitle: 'চিকিৎসককে দেখানোর জন্য বাংলা PDF',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const PdfExportScreen()),
                  ),
                ),
                Divider(height: 1),
                _menuTile(
                  icon: Icons.menu_book_outlined,
                  iconBg: p.severityLowBg,
                  iconColor: p.severityLow,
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
                      color: p.primary),
                  title: Text(
                    'ওষুধের নোটিফিকেশন',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('সব অফলাইন রিমাইন্ডার চালু/বন্ধ করুন'),
                  value: notifEnabled,
                  onChanged: _toggleNotifications,
                ),
                Divider(height: 1),
                SwitchListTile(
                  secondary: Icon(Icons.cloud_sync_outlined, color: p.primary),
                  title: Text(
                    'ব্যাকআপ রিমাইন্ডার',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('নিয়মিত Google Drive ব্যাকআপ মনে করিয়ে দেবে'),
                  value: backupReminderEnabled,
                  onChanged: _toggleBackupReminder,
                ),
                if (backupReminderEnabled)
                  Padding(
                    padding: EdgeInsets.fromLTRB(16, 0, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'রিমাইন্ডারের ব্যবধান (রাত ৮:০০ টায়)',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: p.textSecondary,
                          ),
                        ),
                        SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            ChoiceChip(
                              label: Text('প্রতিদিন'),
                              selected: backupFreqDays == 1,
                              onSelected: (_) => _setBackupFrequency(1),
                            ),
                            ChoiceChip(
                              label: Text('প্রতি সপ্তাহে'),
                              selected: backupFreqDays == 7,
                              onSelected: (_) => _setBackupFrequency(7),
                            ),
                            ChoiceChip(
                              label: Text('প্রতি মাসে'),
                              selected: backupFreqDays == 30,
                              onSelected: (_) => _setBackupFrequency(30),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                Divider(height: 1),
                _menuTile(
                  icon: Icons.privacy_tip_outlined,
                  iconBg: p.primaryLight,
                  iconColor: p.primaryDark,
                  title: 'গোপনীয়তা ও ডেটা সুরক্ষা',
                  subtitle: 'অফলাইন সংরক্ষণ ও appDataFolder তথ্য',
                  onTap: _showPrivacySheet,
                ),
                Divider(height: 1),
                _menuTile(
                  icon: Icons.verified_user_outlined,
                  iconBg: p.accentLight,
                  iconColor: p.accent,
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
              color: p.primarySoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: p.primary.withValues(alpha: 0.22),
              ),
            ),
            child: Column(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  padding: EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.border),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      AppConstants.appLogoAsset,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  '${AppConstants.appNameBn} (${AppConstants.appNameEn})',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: p.primaryDark,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'সংস্করণ ${AppConstants.appVersion} • অফলাইন-ফার্স্ট ও ব্যক্তিগত',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: p.textSecondary,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'আপনার সব তথ্য ডিফল্টভাবে SQLite ও Hive ডাটাবেসে আপনার ডিভাইসেই সংরক্ষিত থাকে। চাইলে আপনি নিজস্ব Gmail অ্যাকাউন্ট দিয়ে ব্যক্তিগত ও গোপন Google Drive (appDataFolder)-এ ব্যাকআপ ও রিস্টোর করতে পারবেন — কোনো Firebase বা আলাদা সার্ভার ব্যবহার করা হয় না।',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: p.textSecondary,
                    height: 1.45,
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
    final p = context.palette;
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
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: p.textPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: 12.5, color: p.textSecondary),
      ),
      trailing: Icon(Icons.chevron_right, color: p.textMuted),
      onTap: onTap,
    );
  }
}
