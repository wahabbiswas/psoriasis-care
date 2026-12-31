import 'package:flutter/material.dart';

import '../../services/database_helper.dart';
import '../../services/google_drive_backup_service.dart';
import '../../services/notification_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_strings.dart';
import '../../utils/constants.dart';
import '../../widgets/language_picker_sheet.dart';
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

  bool get _isEn => SettingsService.instance.isEnglish;

  Future<void> _restoreGoogleSessionSilently() async {
    final account = await GoogleDriveBackupService.instance.trySilentSignIn();
    if (account != null && mounted) {
      setState(() {});
    }
  }

  String _formatSize(int bytes, {required bool isEn}) {
    if (bytes <= 0) return isEn ? '0 KB' : '০ KB';
    final kb = bytes / 1024;
    if (kb < 1024) {
      return '${AppText.decimal(kb, decimals: 0, isEnglish: isEn)} KB';
    }
    final mb = kb / 1024;
    return '${AppText.decimal(mb, decimals: 2, isEnglish: isEn)} MB';
  }

  String _themeModeLabel(ThemeMode mode, {required bool isEn}) {
    switch (mode) {
      case ThemeMode.light:
        return isEn ? 'Light mode is active' : 'হালকা মোড চালু আছে';
      case ThemeMode.dark:
        return isEn ? 'Dark mode is active' : 'ডার্ক মোড চালু আছে';
      case ThemeMode.system:
        return isEn
            ? 'Follows device theme automatically'
            : 'ডিভাইসের থিম অনুযায়ী স্বয়ংক্রিয়';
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

  String _backupFrequencyLabel(int days, {required bool isEn}) {
    switch (days) {
      case 1:
        return isEn ? 'Daily' : 'প্রতিদিন';
      case 3:
        return isEn ? 'Every 3 days' : 'প্রতি ৩ দিন';
      case 30:
        return isEn ? 'Monthly' : 'মাসিক';
      default:
        return isEn ? 'Weekly' : 'সাপ্তাহিক';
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

  Future<void> _setLanguage(String code) async {
    await SettingsService.instance.setLanguage(code);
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
    final isEn = _isEn;
    setState(() {
      _cloudBusy = true;
      _cloudStatusText = isEn
          ? 'Connecting Gmail account...'
          : 'Gmail অ্যাকাউন্ট সংযোগ হচ্ছে...';
    });
    try {
      final account = await GoogleDriveBackupService.instance.signIn();
      if (account != null) {
        if (SettingsService.instance.userName.isEmpty &&
            (account.displayName?.trim().isNotEmpty ?? false)) {
          await SettingsService.instance.setUserName(account.displayName!);
          widget.onDataChanged?.call();
        }
        _showSnack(
          isEn
              ? 'Signed in successfully: ${account.email}'
              : 'সফলভাবে লগইন হয়েছে: ${account.email}',
        );
      }
    } on DriveBackupException catch (e) {
      _showSnack(e.message, isError: true);
    } catch (_) {
      _showSnack(
        isEn
            ? 'Could not sign in with Gmail. Please try again.'
            : 'Gmail লগইন করা যায়নি। আবার চেষ্টা করুন।',
        isError: true,
      );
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
    final isEn = _isEn;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('লগআউট করবেন?', 'Sign out?')),
        content: Text(
          ctx.tr(
            'লগআউট করলে আপনার ফোনের সংরক্ষিত কোনো তথ্য মুছবে না। অ্যাপ আগের মতোই অফলাইনে চলবে।',
            'Signing out will not delete any data saved on your phone. The app continues working offline.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(ctx.tr('বাতিল', 'Cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(ctx.tr('লগআউট', 'Sign out')),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await GoogleDriveBackupService.instance.signOut();
    if (mounted) setState(() {});
    _showSnack(
      isEn
          ? 'Signed out from Gmail account.'
          : 'Gmail অ্যাকাউন্ট থেকে লগআউট হয়েছে।',
    );
  }

  Future<void> _backupNow() async {
    final isEn = _isEn;
    setState(() {
      _cloudBusy = true;
      _cloudStatusText = isEn
          ? 'Compressing photos & backing up to Google Drive...'
          : 'ছবি কম্প্রেস ও Google Drive-এ ব্যাকআপ হচ্ছে...';
    });
    try {
      final summary = await GoogleDriveBackupService.instance.backupNow();
      final skippedNote = summary.skippedImages > 0
          ? (isEn
              ? ' (${summary.skippedImages} missing photo(s) skipped)'
              : ' (${AppText.digits(summary.skippedImages, isEnglish: false)}টি অনুপস্থিত ছবি বাদ পড়েছে)')
          : '';
      if (isEn) {
        _showSnack(
          'Backup complete (${_formatSize(summary.sizeBytes, isEn: true)}): '
          '${summary.symptomsCount} symptoms, '
          '${summary.triggersCount} triggers, '
          '${summary.medicationsCount} meds, '
          '${summary.photosCount} photos, '
          '${summary.prescriptionsCount} prescriptions, '
          '${summary.personalNotesCount} notes$skippedNote.',
        );
      } else {
        _showSnack(
          'ব্যাকআপ সম্পন্ন (${_formatSize(summary.sizeBytes, isEn: false)}): '
          '${AppText.digits(summary.symptomsCount, isEnglish: false)} লক্ষণ, '
          '${AppText.digits(summary.triggersCount, isEnglish: false)} ট্রিগার, '
          '${AppText.digits(summary.medicationsCount, isEnglish: false)} ওষুধ, '
          '${AppText.digits(summary.photosCount, isEnglish: false)} ছবি, '
          '${AppText.digits(summary.prescriptionsCount, isEnglish: false)} প্রেসক্রিপশন ও '
          '${AppText.digits(summary.personalNotesCount, isEnglish: false)} নোট$skippedNote।',
        );
      }
    } on DriveBackupException catch (e) {
      _showSnack(e.message, isError: true);
    } catch (e) {
      final msg = e.toString();
      final shortMsg = msg.length > 140 ? msg.substring(0, 140) : msg;
      _showSnack(
        isEn ? 'Backup error: $shortMsg' : 'ব্যাকআপ ত্রুটি: $shortMsg',
        isError: true,
      );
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
    final isEn = _isEn;
    setState(() {
      _cloudBusy = true;
      _cloudStatusText = isEn
          ? 'Checking backup details on Google Drive...'
          : 'Google Drive-এ ব্যাকআপ ও বিবরণ যাচাই হচ্ছে...';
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
      _showSnack(
        isEn
            ? 'Could not check cloud backup.'
            : 'ক্লাউড ব্যাকআপ পরীক্ষা করা যায়নি।',
        isError: true,
      );
      return;
    }

    if (!mounted) return;
    setState(() {
      _cloudBusy = false;
      _cloudStatusText = '';
    });

    if (preview == null) {
      _showSnack(
        isEn
            ? 'No backup found in your Google Drive yet.'
            : 'আপনার Google Drive-এ এখনো কোনো ব্যাকআপ পাওয়া যায়নি।',
        isError: true,
      );
      return;
    }

    final confirm = await _showRestoreConfirmDialog(preview);
    if (confirm != true) return;

    setState(() {
      _cloudBusy = true;
      _cloudStatusText = isEn
          ? 'Restoring records & photos from cloud...'
          : 'ক্লাউড থেকে তথ্য ও ছবি রিস্টোর হচ্ছে...';
    });

    try {
      final summary = await GoogleDriveBackupService.instance.restoreFromCloud(
        preloadedZipBytes: preview.zipBytes,
        preloadedModifiedTime: preview.modifiedTime,
      );
      widget.onDataChanged?.call();
      if (isEn) {
        _showSnack(
          'Restore complete: '
          '${summary.symptomsCount} symptoms, '
          '${summary.triggersCount} triggers, '
          '${summary.medicationsCount} meds, '
          '${summary.photosCount} photos, '
          '${summary.prescriptionsCount} prescriptions, '
          '${summary.personalNotesCount} notes.',
        );
      } else {
        _showSnack(
          'রিস্টোর সম্পন্ন: '
          '${AppText.digits(summary.symptomsCount, isEnglish: false)} লক্ষণ, '
          '${AppText.digits(summary.triggersCount, isEnglish: false)} ট্রিগার, '
          '${AppText.digits(summary.medicationsCount, isEnglish: false)} ওষুধ, '
          '${AppText.digits(summary.photosCount, isEnglish: false)} ছবি, '
          '${AppText.digits(summary.prescriptionsCount, isEnglish: false)} প্রেসক্রিপশন ও '
          '${AppText.digits(summary.personalNotesCount, isEnglish: false)} নোট।',
        );
      }
    } on DriveBackupException catch (e) {
      _showSnack(e.message, isError: true);
    } catch (_) {
      _showSnack(
        isEn
            ? 'Cloud restore failed. Please try again.'
            : 'ক্লাউড থেকে রিস্টোর ব্যর্থ হয়েছে। আবার চেষ্টা করুন।',
        isError: true,
      );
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

    return showDialog<bool>(
      context: context,
      builder: (ctx) {
        final p = ctx.palette;
        final isEn = ctx.isEnglish;
        final timeLabel = dt != null
            ? '${AppText.dateFull(dt, isEnglish: isEn)} (${AppText.time12(dt.hour, dt.minute, isEnglish: isEn)})'
            : ctx.tr('অজানা সময়', 'Unknown time');

        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.cloud_download_outlined, color: p.primary, size: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  ctx.tr(
                    'ক্লাউড থেকে রিস্টোর করবেন?',
                    'Restore from cloud?',
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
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
                        ctx.tr('ব্যাকআপের সময়', 'Backup time'),
                        timeLabel,
                      ),
                      const SizedBox(height: 6),
                      _metaLine(
                        p,
                        Icons.data_usage_outlined,
                        ctx.tr('ফাইলের আকার', 'File size'),
                        _formatSize(preview.sizeBytes, isEn: isEn),
                      ),
                      const SizedBox(height: 10),
                      const Divider(height: 1),
                      const SizedBox(height: 10),
                      Text(
                        ctx.tr(
                          'সংরক্ষিত আইটেম (মোট ${AppText.digits(preview.totalItems, isEnglish: false)}টি)',
                          'Saved items (${preview.totalItems} total)',
                        ),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: p.primaryDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _countBadge(
                            p,
                            ctx.tr('লক্ষণ', 'Symptoms'),
                            preview.symptomsCount,
                            isEn: isEn,
                          ),
                          _countBadge(
                            p,
                            ctx.tr('ট্রিগার', 'Triggers'),
                            preview.triggersCount,
                            isEn: isEn,
                          ),
                          _countBadge(
                            p,
                            ctx.tr('ওষুধ', 'Meds'),
                            preview.medicationsCount,
                            isEn: isEn,
                          ),
                          _countBadge(
                            p,
                            ctx.tr('ছবি', 'Photos'),
                            preview.photosCount,
                            isEn: isEn,
                          ),
                          _countBadge(
                            p,
                            ctx.tr('প্রেসক্রিপশন', 'Prescriptions'),
                            preview.prescriptionsCount,
                            isEn: isEn,
                          ),
                          _countBadge(
                            p,
                            ctx.tr('নোট', 'Notes'),
                            preview.personalNotesCount,
                            isEn: isEn,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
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
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          ctx.tr(
                            'রিস্টোর করলে ফোনের বর্তমান লক্ষণ, ট্রিগার, ওষুধ, ছবি, প্রেসক্রিপশন, ব্যক্তিগত নোট ও প্রোফাইল তথ্য এই ক্লাউড ব্যাকআপ দিয়ে প্রতিস্থাপিত হবে।',
                            'Restoring replaces current symptoms, triggers, medications, photos, prescriptions, personal notes, and profile info on this device with this cloud backup.',
                          ),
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
              child: Text(ctx.tr('বাতিল', 'Cancel')),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(ctx.tr('হ্যাঁ, রিস্টোর করুন', 'Yes, Restore')),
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
        const SizedBox(width: 6),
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

  Widget _countBadge(
    AppPalette p,
    String label,
    int count, {
    required bool isEn,
  }) {
    final text = isEn
        ? '$label: $count'
        : '$label: ${AppText.digits(count, isEnglish: false)}টি';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.border),
      ),
      child: Text(
        text,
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
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: p.primaryLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.privacy_tip_outlined,
                          color: p.primaryDark, size: 22),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        ctx.tr(
                          'গোপনীয়তা ও ডেটা নীতি',
                          'Privacy & Data Policy',
                        ),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _privacyPoint(
                  p,
                  Icons.phone_android_outlined,
                  ctx.tr(
                    'ডিভাইসে অফলাইন সংরক্ষণ',
                    'Offline on-device storage',
                  ),
                  ctx.tr(
                    'আপনার সব লক্ষণ, ট্রিগার, ওষুধ, ছবি, প্রেসক্রিপশন ও ব্যক্তিগত নোট ডিফল্টভাবে শুধু আপনার ফোনের SQLite ও Hive ডাটাবেসে সংরক্ষিত থাকে।',
                    'All symptoms, triggers, medications, photos, prescriptions, and personal notes stay stored locally in SQLite & Hive by default.',
                  ),
                ),
                _privacyPoint(
                  p,
                  Icons.cloud_done_outlined,
                  ctx.tr(
                    'গোপন Google Drive ব্যাকআপ (appDataFolder)',
                    'Private Google Drive backup (appDataFolder)',
                  ),
                  ctx.tr(
                    'আপনি চাইলে নিজে Gmail লগইন করে ব্যাকআপ নিতে পারবেন। এই ফাইলটি আপনার Drive-এর appDataFolder-এ গোপনভাবে থাকে এবং অন্য কোনো অ্যাপ দেখতে পায় না।',
                    'Optionally sign in with Gmail to back up to your hidden Drive appDataFolder, inaccessible to other apps.',
                  ),
                ),
                _privacyPoint(
                  p,
                  Icons.block_outlined,
                  ctx.tr(
                    'কোনো বিজ্ঞাপন বা ট্র্যাকিং নেই',
                    'No ads or third-party tracking',
                  ),
                  ctx.tr(
                    'অ্যাপটি কোনো বিজ্ঞাপন নেটওয়ার্ক বা বিশ্লেষণমূলক ট্র্যাকিং সার্ভারে আপনার ব্যক্তিগত স্বাস্থ্য তথ্য পাঠায় না।',
                    'Your personal health records are never sent to advertising networks or analytics tracking servers.',
                  ),
                ),
                _privacyPoint(
                  p,
                  Icons.manage_accounts_outlined,
                  ctx.tr(
                    'সম্পূর্ণ নিয়ন্ত্রণ আপনার হাতে',
                    'Full control in your hands',
                  ),
                  ctx.tr(
                    'যেকোনো সময় রেকর্ড মুছে ফেলতে, PDF রিপোর্ট তৈরি করতে বা Gmail থেকে লগআউট করতে পারবেন।',
                    'Delete records, export PDF reports, or sign out of Gmail at any time.',
                  ),
                ),
                const SizedBox(height: 10),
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
                        icon: const Icon(Icons.verified_user_outlined, size: 18),
                        label: Text(
                          ctx.tr('চিকিৎসাগত সতর্কবার্তা', 'Medical Disclaimer'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: Text(ctx.tr('বুঝেছি', 'Got it')),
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
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: p.primary),
          const SizedBox(width: 10),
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
                const SizedBox(height: 2),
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
        title: Text(ctx.tr('ব্যক্তিগত তথ্য', 'Personal Info')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: ctx.tr('আপনার নাম', 'Your name'),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: doctorCtrl,
                decoration: InputDecoration(
                  labelText: ctx.tr('নিয়মিত চিকিৎসকের নাম', 'Doctor name'),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: ctx.tr(
                    'চিকিৎসকের ফোন / সিরিয়াল',
                    'Doctor phone / appointment line',
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(ctx.tr('বাতিল', 'Cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(ctx.tr('সংরক্ষণ', 'Save')),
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

  Widget _buildProfileAndCloudCard(AppPalette p, bool isEn) {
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
        : (userName.isNotEmpty
            ? userName
            : context.tr('আপনার নাম যোগ করুন', 'Add your name'));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                const SizedBox(width: 12),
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
                              ? context.tr(
                                  'পিডিএফ রিপোর্টের জন্য নাম/চিকিৎসকের তথ্য যোগ করুন',
                                  'Add name/doctor info for PDF reports',
                                )
                              : context.tr(
                                  'চিকিৎসক: $doctorName',
                                  'Doctor: $doctorName',
                                ),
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
                  tooltip: context.tr('প্রোফাইল সম্পাদনা', 'Edit profile'),
                  icon: Icon(Icons.edit_outlined, color: p.primary),
                  onPressed: _editProfile,
                ),
                if (signedIn)
                  IconButton(
                    tooltip: context.tr('লগআউট', 'Sign out'),
                    icon: Icon(Icons.logout, color: p.textSecondary),
                    onPressed: _cloudBusy ? null : _signOutGoogle,
                  ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(Icons.cloud_done_outlined, size: 18, color: p.primaryDark),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    context.tr(
                      'ঐচ্ছিক Google Drive ব্যাকআপ (appDataFolder)',
                      'Optional Google Drive Backup (appDataFolder)',
                    ),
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
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: p.accentLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.accent.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.schedule_outlined, size: 16, color: p.accent),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        lastBackup == null
                            ? context.tr(
                                'ব্যাকআপ রিমাইন্ডার চালু আছে — প্রথম ব্যাকআপ নিন।',
                                'Backup reminder is on — take your first backup.',
                              )
                            : context.tr(
                                'ব্যাকআপ নেওয়ার সময় হয়েছে (সর্বশেষ ব্যাকআপ: ${AppText.relativeDate(lastBackup, isEnglish: false)})।',
                                'Time to back up (last backup: ${AppText.relativeDate(lastBackup, isEnglish: true)}).',
                              ),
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
            const SizedBox(height: 6),
            Text(
              signedIn
                  ? (lastBackup != null
                      ? context.tr(
                          'সর্বশেষ ব্যাকআপ: ${AppText.dateFull(lastBackup, isEnglish: false)}, ${AppText.time12(lastBackup.hour, lastBackup.minute, isEnglish: false)} (${_formatSize(lastBackupSize, isEn: false)})',
                          'Last backup: ${AppText.dateFull(lastBackup, isEnglish: true)}, ${AppText.time12(lastBackup.hour, lastBackup.minute, isEnglish: true)} (${_formatSize(lastBackupSize, isEn: true)})',
                        )
                      : context.tr(
                          'এখনো কোনো ক্লাউড ব্যাকআপ নেওয়া হয়নি।',
                          'No cloud backup taken yet.',
                        ))
                  : context.tr(
                      'লগইন ছাড়াই অ্যাপ সম্পূর্ণ অফলাইনে কাজ করে। চাইলে নিজের Gmail দিয়ে বিনামূল্যে গোপন Google Drive ব্যাকআপ রাখতে পারেন।',
                      'The app works fully offline without sign-in. Optionally connect Gmail for free private Google Drive backup.',
                    ),
              style: TextStyle(
                fontSize: 12.5,
                color: p.textSecondary,
                height: 1.4,
              ),
            ),
            if (_cloudBusy) ...[
              const SizedBox(height: 12),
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
                  const SizedBox(width: 10),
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
            const SizedBox(height: 12),
            if (!signedIn)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _cloudBusy ? null : _signInWithGoogle,
                  icon: const Icon(Icons.login_rounded, size: 20),
                  label: Text(
                    context.tr(
                      'Gmail দিয়ে লগইন করুন',
                      'Sign in with Gmail',
                    ),
                  ),
                ),
              )
            else
              Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _cloudBusy ? null : _backupNow,
                      icon: const Icon(Icons.cloud_upload_outlined, size: 20),
                      label: Text(
                        context.tr('এখনই ব্যাকআপ নিন', 'Back up now'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _cloudBusy ? null : _restoreFromCloud,
                      icon: const Icon(Icons.cloud_download_outlined, size: 20),
                      label: Text(
                        context.tr(
                          'ক্লাউড থেকে রিস্টোর করুন',
                          'Restore from cloud',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageSelectorCard(AppPalette p, bool isEn) {
    final currentLang = SettingsService.instance.languageCode;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => LanguagePickerSheet.show(context),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: p.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.language_rounded,
                      color: p.primaryDark,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('ভাষা / Language', 'Language / ভাষা'),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: p.textPrimary,
                          ),
                        ),
                        Text(
                          isEn
                              ? 'Currently showing English (en)'
                              : 'বর্তমানে বাংলা (bn) চালু আছে',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: p.textMuted),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: 'bn',
                    label: Text('বাংলা'),
                  ),
                  ButtonSegment(
                    value: 'en',
                    label: Text('English'),
                  ),
                ],
                selected: {currentLang},
                onSelectionChanged: (selection) {
                  if (selection.isNotEmpty) {
                    _setLanguage(selection.first);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeSelectorCard(AppPalette p, bool isEn) {
    final currentMode = SettingsService.instance.themeMode;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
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
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('অ্যাপের থিম', 'App Theme'),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        ),
                      ),
                      Text(
                        _themeModeLabel(currentMode, isEn: isEn),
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
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: ThemeMode.system,
                    icon: const Icon(Icons.brightness_auto_outlined, size: 17),
                    label: Text(context.tr('সিস্টেম', 'System')),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    icon: const Icon(Icons.light_mode_outlined, size: 17),
                    label: Text(context.tr('হালকা', 'Light')),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    icon: const Icon(Icons.dark_mode_outlined, size: 17),
                    label: Text(context.tr('ডার্ক', 'Dark')),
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

  Widget _buildSettingsCard(AppPalette p, bool isEn) {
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
              context.tr('ওষুধের নোটিফিকেশন', 'Medication Notifications'),
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
            subtitle: Text(
              context.tr(
                'সব অফলাইন রিমাইন্ডার চালু/বন্ধ করুন',
                'Turn all offline medication reminders on or off',
              ),
              style: TextStyle(color: p.textSecondary),
            ),
            value: notifEnabled,
            onChanged: _toggleNotifications,
          ),
          const Divider(height: 1),
          SwitchListTile(
            secondary: Icon(Icons.cloud_sync_outlined, color: p.primary),
            title: Text(
              context.tr('ব্যাকআপ রিমাইন্ডার', 'Backup Reminder'),
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
            subtitle: Text(
              backupReminderEnabled
                  ? context.tr(
                      '${_backupFrequencyLabel(backupReminderDays, isEn: false)} ব্যাকআপ নেওয়ার কথা মনে করিয়ে দেবে',
                      'Reminds you ${_backupFrequencyLabel(backupReminderDays, isEn: true).toLowerCase()} to back up',
                    )
                  : context.tr(
                      'নিয়মিত Google Drive ব্যাকআপের কথা মনে রাখুন',
                      'Stay reminded to back up to Google Drive',
                    ),
              style: TextStyle(color: p.textSecondary),
            ),
            value: backupReminderEnabled,
            onChanged: _toggleBackupReminder,
          ),
          if (backupReminderEnabled) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('রিমাইন্ডারের ব্যবধান', 'Reminder frequency'),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: p.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: SettingsService.backupReminderFrequencyOptions
                        .map((days) {
                      return ChoiceChip(
                        label: Text(_backupFrequencyLabel(days, isEn: isEn)),
                        selected: backupReminderDays == days,
                        onSelected: (_) => _setBackupReminderDays(days),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
          const Divider(height: 1),
          _menuTile(
            p: p,
            icon: Icons.privacy_tip_outlined,
            iconBg: p.infoBg,
            iconColor: p.info,
            title: context.tr('গোপনীয়তা ও ডেটা নীতি', 'Privacy & Data Policy'),
            subtitle: context.tr(
              'তথ্য কোথায় ও কীভাবে নিরাপদে সংরক্ষিত থাকে',
              'How and where your data is stored safely',
            ),
            onTap: _showPrivacySheet,
          ),
          const Divider(height: 1),
          _menuTile(
            p: p,
            icon: Icons.verified_user_outlined,
            iconBg: p.accentLight,
            iconColor: p.accent,
            title: context.tr('চিকিৎসাগত সতর্কবার্তা', 'Medical Disclaimer'),
            subtitle: context.tr(
              'গুরুত্বপূর্ণ ব্যবহার নির্দেশিকা ও সীমাবদ্ধতা',
              'Important usage guidance and limitations',
            ),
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
    final isEn = context.isEnglish;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('আরও সেবা ও সেটিংস', 'More & Settings')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
        children: [
          _buildProfileAndCloudCard(p),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                _menuTile(
                  p: p,
                  icon: Icons.bolt_outlined,
                  iconBg: p.severityModerateBg,
                  iconColor: p.severityModerate,
                  title: context.tr('ট্রিগার ডায়েরি', 'Trigger Diary'),
                  subtitle: context.tr(
                    'ফ্লেয়ার-আপের কারণ ও বিশ্লেষণ',
                    'Track and analyze flare-up triggers',
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const TriggerDiaryScreen()),
                  ),
                ),
                const Divider(height: 1),
                _menuTile(
                  p: p,
                  icon: Icons.folder_shared_outlined,
                  iconBg: p.infoBg,
                  iconColor: p.info,
                  title:
                      context.tr('প্রেসক্রিপশন ভল্ট', 'Prescription Vault'),
                  subtitle: context.tr(
                    'সব প্রেসক্রিপশন ও পরবর্তী ভিজিট',
                    'All prescriptions and follow-up visits',
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const PrescriptionVaultScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                _menuTile(
                  p: p,
                  icon: Icons.picture_as_pdf_outlined,
                  iconBg: p.primaryLight,
                  iconColor: p.primary,
                  title:
                      context.tr('পিডিএফ রিপোর্ট এক্সপোর্ট', 'Export PDF Report'),
                  subtitle: context.tr(
                    'চিকিৎসককে দেখানোর জন্য বাংলা PDF',
                    'Printable Bengali PDF report for doctors',
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const PdfExportScreen()),
                  ),
                ),
                const Divider(height: 1),
                _menuTile(
                  p: p,
                  icon: Icons.menu_book_outlined,
                  iconBg: p.severityLowBg,
                  iconColor: p.severityLow,
                  title: context.tr(
                    'সোরিয়াসিস যত্ন নির্দেশিকা',
                    'Psoriasis Care Guide',
                  ),
                  subtitle: context.tr(
                    'দৈনন্দিন ত্বকের যত্ন ও সতর্কতামূলক তথ্য',
                    'Daily skin care and warning signs',
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CareGuideScreen()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildLanguageSelectorCard(p, isEn),
          const SizedBox(height: 16),
          _buildThemeSelectorCard(p, isEn),
          const SizedBox(height: 16),
          _buildSettingsCard(p, isEn),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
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
                  padding: const EdgeInsets.all(4),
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
                const SizedBox(height: 10),
                Text(
                  '${AppConstants.appNameBn} (${AppConstants.appNameEn})',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: p.primaryDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  context.tr(
                    'সংস্করণ ${AppConstants.appVersion} • অফলাইন-ফার্স্ট ও ব্যক্তিগত',
                    'Version ${AppText.appVersion(isEnglish: true)} • Offline-first & Private',
                  ),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr(
                    'আপনার সব ব্যক্তিগত তথ্য ডিফল্টভাবে SQLite ও Hive ডাটাবেসে আপনার ডিভাইসেই সংরক্ষিত থাকে। চাইলে নিজস্ব Gmail দিয়ে Google Drive (appDataFolder)-এ ব্যাকআপ ও রিস্টোর করতে পারবেন।',
                    'All personal records stay stored locally in SQLite & Hive by default. Optionally back up and restore privately in your own Google Drive (appDataFolder).',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: p.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  children: [
                    TextButton(
                      onPressed: _showPrivacySheet,
                      style: TextButton.styleFrom(
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        context.tr('গোপনীয়তা নীতি', 'Privacy Policy'),
                        style: const TextStyle(fontSize: 12.5),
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
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        context.tr('চিকিৎসাগত সতর্কবার্তা', 'Medical Disclaimer'),
                        style: const TextStyle(fontSize: 12.5),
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
