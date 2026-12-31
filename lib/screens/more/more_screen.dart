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

  String _themeModeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'হালকা মোড চালু আছে';
      case ThemeMode.dark:
        return 'ডার্ক মোড চালু আছে';
      case ThemeMode.system:
        return 'ডিভাইসের থিম অনুযায়ী স্বয়ংক্রিয়';
    }
  }

  IconData _themeModeIcon(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return Icons.light_mode_outlined;
      case ThemeMode.dark:
        return Icons.dark_mode_outlined;
      case ThemeMode.system:
        return Icons.brightness_auto_outlined;
    }
  }

  String _backupFrequencyLabel(int days) {
    switch (days) {
      case 1:
        return 'প্রতিদিন';
      case 3:
        return 'প্রতি ৩ দিন';
      case 30:
        return 'মাসিক';
      default:
        return 'সাপ্তাহিক';
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    final scheme = Theme.of(context).colorScheme;
    final p = context.palette;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: isError ? scheme.error : p.snackBarBg,
        content: Text(
          message,
          style: TextStyle(
            color: isError ? scheme.onError : p.snackBarFg,
          ),
        ),
      ),
    );
  }

  Future<void> _setThemeMode(ThemeMode mode) async {
    await SettingsService.instance.setThemeMode(mode);
    if (mounted) setState(() {});
  }

  Future<void> _toggleBackupReminder(bool enabled) async {
    await SettingsService.instance.setBackupReminderEnabled(enabled);
    try {
      if (enabled) {
        await NotificationService.instance.requestPermissions();
        await NotificationService.instance.scheduleBackupReminder();
      } else {
        await NotificationService.instance.cancelBackupReminder();
      }
    } catch (_) {
      // Keep local setting persisted even if notification scheduling fails.
    }
    if (mounted) setState(() {});
  }

  Future<void> _setBackupReminderDays(int days) async {
    await SettingsService.instance.setBackupReminderDays(days);
    try {
      if (SettingsService.instance.backupReminderEnabled) {
        await NotificationService.instance.scheduleBackupReminder();
      }
    } catch (_) {
      // Keep local frequency persisted even if notification scheduling fails.
    }
    if (mounted) setState(() {});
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
        '${BnFormat.digits(summary.photosCount)} ছবি, '
        '${BnFormat.digits(summary.prescriptionsCount)} প্রেসক্রিপশন ও '
        '${BnFormat.digits(summary.personalNotesCount)} নোট$skippedNote।',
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
      _cloudStatusText = 'Google Drive-এ ব্যাকআপ ও বিবরণ যাচাই হচ্ছে...';
    });

    RemoteBackupPreview? preview;
    try {
      preview =
          await GoogleDriveBackupService.instance.fetchRemoteBackupPreview();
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

    if (preview == null) {
      _showSnack('আপনার Google Drive-এ এখনো কোনো ব্যাকআপ পাওয়া যায়নি।',
          isError: true);
      return;
    }

    final confirm = await _showRestoreConfirmDialog(preview);
    if (confirm != true) return;

    setState(() {
      _cloudBusy = true;
      _cloudStatusText = 'ক্লাউড থেকে তথ্য ও ছবি রিস্টোর হচ্ছে...';
    });

    try {
      final summary = await GoogleDriveBackupService.instance.restoreFromCloud(
        preloadedZipBytes: preview.zipBytes,
        preloadedModifiedTime: preview.modifiedTime,
      );
      widget.onDataChanged?.call();
      _showSnack(
        'রিস্টোর সম্পন্ন: '
        '${BnFormat.digits(summary.symptomsCount)} লক্ষণ, '
        '${BnFormat.digits(summary.triggersCount)} ট্রিগার, '
        '${BnFormat.digits(summary.medicationsCount)} ওষুধ, '
        '${BnFormat.digits(summary.photosCount)} ছবি, '
        '${BnFormat.digits(summary.prescriptionsCount)} প্রেসক্রিপশন ও '
        '${BnFormat.digits(summary.personalNotesCount)} নোট।',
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

  Future<bool?> _showRestoreConfirmDialog(RemoteBackupPreview preview) {
    final dt = preview.displayTime;
    final timeLabel = dt != null
        ? '${BnFormat.dateFull(dt)} (${BnFormat.time12(dt.hour, dt.minute)})'
        : 'অজানা সময়';

    return showDialog<bool>(
      context: context,
      builder: (ctx) {
        final p = ctx.palette;
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.cloud_download_outlined, color: p.primary, size: 24),
              SizedBox(width: 8),
              Expanded(child: Text('ক্লাউড থেকে রিস্টোর করবেন?')),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _metaLine(
                        p,
                        Icons.schedule_outlined,
                        'ব্যাকআপের সময়',
                        timeLabel,
                      ),
                      SizedBox(height: 6),
                      _metaLine(
                        p,
                        Icons.data_usage_outlined,
                        'ফাইলের আকার',
                        _formatSize(preview.sizeBytes),
                      ),
                      SizedBox(height: 10),
                      Divider(height: 1),
                      SizedBox(height: 10),
                      Text(
                        'সংরক্ষিত আইটেম (মোট ${BnFormat.digits(preview.totalItems)}টি)',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: p.primaryDark,
                        ),
                      ),
                      SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _countBadge(p, 'লক্ষণ', preview.symptomsCount),
                          _countBadge(p, 'ট্রিগার', preview.triggersCount),
                          _countBadge(p, 'ওষুধ', preview.medicationsCount),
                          _countBadge(p, 'ছবি', preview.photosCount),
                          _countBadge(
                              p, 'প্রেসক্রিপশন', preview.prescriptionsCount),
                          _countBadge(p, 'নোট', preview.personalNotesCount),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 12),
                Container(
                  padding: EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: p.accentLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: p.accent.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.warning_amber_rounded,
                          size: 18, color: p.accent),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'রিস্টোর করলে ফোনের বর্তমান লক্ষণ, ট্রিগার, ওষুধ, ছবি, প্রেসক্রিপশন, ব্যক্তিগত নোট ও প্রোফাইল তথ্য এই ক্লাউড ব্যাকআপ দিয়ে প্রতিস্থাপিত হবে।',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: p.accentText,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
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
              child: Text('হ্যাঁ, রিস্টোর করুন'),
            ),
          ],
        );
      },
    );
  }

  Widget _metaLine(AppPalette p, IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: p.primaryDark),
        SizedBox(width: 6),
        Expanded(
          child: Text(
            '$label: $value',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: p.textPrimary,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }

  Widget _countBadge(AppPalette p, String label, int count) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.border),
      ),
      child: Text(
        '$label: ${BnFormat.digits(count)}টি',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: p.textPrimary,
        ),
      ),
    );
  }

  void _showPrivacySheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        final p = ctx.palette;
        return SafeArea(
          child: SingleChildScrollView(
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
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.privacy_tip_outlined,
                          color: p.primaryDark, size: 22),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'গোপনীয়তা ও ডেটা নীতি',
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
                  p,
                  Icons.phone_android_outlined,
                  'ডিভাইসে অফলাইন সংরক্ষণ',
                  'আপনার সব লক্ষণ, ট্রিগার, ওষুধ, ছবি, প্রেসক্রিপশন ও ব্যক্তিগত নোট ডিফল্টভাবে শুধু আপনার ফোনের SQLite ও Hive ডাটাবেসে সংরক্ষিত থাকে।',
                ),
                _privacyPoint(
                  p,
                  Icons.cloud_done_outlined,
                  'গোপন Google Drive ব্যাকআপ (appDataFolder)',
                  'আপনি চাইলে নিজে Gmail লগইন করে ব্যাকআপ নিতে পারবেন। এই ফাইলটি আপনার Drive-এর appDataFolder-এ গোপনভাবে থাকে এবং অন্য কোনো অ্যাপ দেখতে পায় না।',
                ),
                _privacyPoint(
                  p,
                  Icons.block_outlined,
                  'কোনো থার্ড-পার্টি সার্ভার বা ট্র্যাকিং নেই',
                  'অ্যাপটি কোনো Firebase, বিজ্ঞাপন নেটওয়ার্ক বা বিশ্লেষণমূলক ট্র্যাকিং সার্ভারে আপনার স্বাস্থ্য তথ্য পাঠায় না।',
                ),
                _privacyPoint(
                  p,
                  Icons.manage_accounts_outlined,
                  'সম্পূর্ণ নিয়ন্ত্রণ আপনার হাতে',
                  'যেকোনো সময় রেকর্ড মুছে ফেলতে, PDF রিপোর্ট তৈরি করতে বা Gmail থেকে লগআউট করতে পারবেন।',
                ),
                SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  const DisclaimerScreen(isGate: false),
                            ),
                          );
                        },
                        icon: Icon(Icons.verified_user_outlined, size: 18),
                        label: Text('চিকিৎসাগত সতর্কবার্তা'),
                      ),
                    ),
                    SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: Text('বুঝেছি'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _privacyPoint(
    AppPalette p,
    IconData icon,
    String title,
    String description,
  ) {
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
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 13,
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
    try {
      if (enabled) {
        await NotificationService.instance.requestPermissions();
        await NotificationService.instance.rescheduleAll(meds);
      } else {
        await NotificationService.instance.cancelAllReminders();
        if (SettingsService.instance.backupReminderEnabled) {
          await NotificationService.instance.scheduleBackupReminder();
        }
      }
    } catch (_) {
      // Keep local setting persisted even if notification APIs fail.
    }
    if (mounted) setState(() {});
  }

  Widget _buildProfileAndCloudCard(AppPalette p) {
    final userName = SettingsService.instance.userName;
    final doctorName = SettingsService.instance.doctorName;
    final driveService = GoogleDriveBackupService.instance;
    final signedIn = driveService.isSignedIn;
    final gName = driveService.displayName;
    final gEmail = driveService.email;
    final lastBackup = SettingsService.instance.lastBackupTime;
    final lastBackupSize = SettingsService.instance.lastBackupSizeBytes;
    final isOverdue = SettingsService.instance.isBackupOverdue;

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
            if (isOverdue) ...[
              SizedBox(height: 8),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: p.accentLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.accent.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.schedule_outlined, size: 16, color: p.accent),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        lastBackup == null
                            ? 'ব্যাকআপ রিমাইন্ডার চালু আছে — প্রথম ব্যাকআপ নিন।'
                            : 'ব্যাকআপ নেওয়ার সময় হয়েছে (সর্বশেষ ব্যাকআপ: ${BnFormat.relativeDate(lastBackup)})।',
                        style: TextStyle(
                          fontSize: 12.2,
                          fontWeight: FontWeight.w600,
                          color: p.accentText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            SizedBox(height: 6),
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

  Widget _buildThemeSelectorCard(AppPalette p) {
    final currentMode = SettingsService.instance.themeMode;

    return Card(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: p.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _themeModeIcon(currentMode),
                    color: p.primaryDark,
                    size: 22,
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'অ্যাপের থিম',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        ),
                      ),
                      Text(
                        _themeModeLabel(currentMode),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: p.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    icon: Icon(Icons.brightness_auto_outlined, size: 17),
                    label: Text('সিস্টেম'),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    icon: Icon(Icons.light_mode_outlined, size: 17),
                    label: Text('হালকা'),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    icon: Icon(Icons.dark_mode_outlined, size: 17),
                    label: Text('ডার্ক'),
                  ),
                ],
                selected: {currentMode},
                onSelectionChanged: (selection) {
                  if (selection.isNotEmpty) {
                    _setThemeMode(selection.first);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsCard(AppPalette p) {
    final notifEnabled = SettingsService.instance.notificationsEnabled;
    final backupReminderEnabled =
        SettingsService.instance.backupReminderEnabled;
    final backupReminderDays = SettingsService.instance.backupReminderDays;

    return Card(
      child: Column(
        children: [
          SwitchListTile(
            secondary:
                Icon(Icons.notifications_active_outlined, color: p.primary),
            title: Text(
              'ওষুধের নোটিফিকেশন',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
            subtitle: Text(
              'সব অফলাইন রিমাইন্ডার চালু/বন্ধ করুন',
              style: TextStyle(color: p.textSecondary),
            ),
            value: notifEnabled,
            onChanged: _toggleNotifications,
          ),
          Divider(height: 1),
          SwitchListTile(
            secondary: Icon(Icons.cloud_sync_outlined, color: p.primary),
            title: Text(
              'ব্যাকআপ রিমাইন্ডার',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
            subtitle: Text(
              backupReminderEnabled
                  ? '${_backupFrequencyLabel(backupReminderDays)} ব্যাকআপ নেওয়ার কথা মনে করিয়ে দেবে'
                  : 'নিয়মিত Google Drive ব্যাকআপের কথা মনে রাখুন',
              style: TextStyle(color: p.textSecondary),
            ),
            value: backupReminderEnabled,
            onChanged: _toggleBackupReminder,
          ),
          if (backupReminderEnabled) ...[
            Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'রিমাইন্ডারের ব্যবধান',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: p.textSecondary,
                    ),
                  ),
                  SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: SettingsService.backupReminderFrequencyOptions
                        .map((days) {
                      return ChoiceChip(
                        label: Text(_backupFrequencyLabel(days)),
                        selected: backupReminderDays == days,
                        onSelected: (_) => _setBackupReminderDays(days),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
          Divider(height: 1),
          _menuTile(
            p: p,
            icon: Icons.privacy_tip_outlined,
            iconBg: p.infoBg,
            iconColor: p.info,
            title: 'গোপনীয়তা ও ডেটা নীতি',
            subtitle: 'তথ্য কোথায় ও কীভাবে নিরাপদে সংরক্ষিত থাকে',
            onTap: _showPrivacySheet,
          ),
          Divider(height: 1),
          _menuTile(
            p: p,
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      appBar: AppBar(title: Text('আরও সেবা ও সেটিংস')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 30),
        children: [
          _buildProfileAndCloudCard(p),
          SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                _menuTile(
                  p: p,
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
                  p: p,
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
                  p: p,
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
                  p: p,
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
          _buildThemeSelectorCard(p),
          SizedBox(height: 16),
          _buildSettingsCard(p),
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
                SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  children: [
                    TextButton(
                      onPressed: _showPrivacySheet,
                      style: TextButton.styleFrom(
                        minimumSize: Size.zero,
                        padding:
                            EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'গোপনীয়তা নীতি',
                        style: TextStyle(fontSize: 12.5),
                      ),
                    ),
                    Text('•', style: TextStyle(color: p.textMuted)),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const DisclaimerScreen(isGate: false),
                        ),
                      ),
                      style: TextButton.styleFrom(
                        minimumSize: Size.zero,
                        padding:
                            EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'চিকিৎসাগত সতর্কবার্তা',
                        style: TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuTile({
    required AppPalette p,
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
