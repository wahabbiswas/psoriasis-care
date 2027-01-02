import 'package:flutter/material.dart';

import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../utils/app_strings.dart';
import '../utils/constants.dart';
import 'home_shell.dart';

class DisclaimerScreen extends StatefulWidget {
  final bool isGate;

  const DisclaimerScreen({super.key, required this.isGate});

  @override
  State<DisclaimerScreen> createState() => _DisclaimerScreenState();
}

class _DisclaimerScreenState extends State<DisclaimerScreen> {
  bool _accepted = false;

  Future<void> _continue() async {
    await SettingsService.instance.setDisclaimerAccepted(true);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeShell()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isEn = context.isEnglish;
    final points =
        isEn ? AppText.disclaimerPointsEn : AppConstants.disclaimerPoints;

    return Scaffold(
      appBar: widget.isGate
          ? null
          : AppBar(
              title: Text(context.tr('চিকিৎসাগত সতর্কবার্তা', 'Medical Disclaimer')),
            ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(20, widget.isGate ? 28 : 16, 20, 20),
                children: [
                  if (widget.isGate) ...[
                    Center(
                      child: Container(
                        width: 96,
                        height: 96,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: p.border),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: Image.asset(
                            AppConstants.appLogoAsset,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isEn ? AppConstants.appNameEn : AppConstants.appNameBn,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: p.primaryDark,
                      ),
                    ),
                    Text(
                      isEn ? AppConstants.appNameBn : AppConstants.appNameEn,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        color: p.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 22),
                  ],
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: p.accentLight,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: p.accent.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          color: p.accent,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr(
                                  'গুরুত্বপূর্ণ চিকিৎসাগত সতর্কবার্তা',
                                  'Important Medical Disclaimer',
                                ),
                                style: TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w700,
                                  color: p.accentTextStrong,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                context.tr(
                                  'ব্যবহারের আগে অনুগ্রহ করে নিচের বিষয়গুলো মনোযোগ দিয়ে পড়ুন।',
                                  'Please read the points below carefully before using the app.',
                                ),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: p.accentText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  ...points.asMap().entries.map(
                        (entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: p.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: p.border),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 26,
                                  height: 26,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: p.primaryLight,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    entry.key == 4
                                        ? Icons.lock_outline
                                        : Icons.check,
                                    size: 15,
                                    color: p.primaryDark,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    entry.value,
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      height: 1.5,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.primarySoft,
                      borderRadius: BorderRadius.circular(14),
                      border:
                          Border.all(color: p.primary.withValues(alpha: 0.22)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.wifi_off_rounded,
                            color: p.primary, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            context.tr(
                              'অফলাইন-ফার্স্ট ও গোপনীয়: লগইন ছাড়াই ইন্টারনেট ছাড়া সব ফিচার কাজ করে। চাইলে আপনার নিজস্ব Google Drive (appDataFolder)-এ ব্যাকআপ রাখতে পারবেন।',
                              'Offline-first & private: Core features work offline without signing in. You can optionally back up to your own private Google Drive (appDataFolder).',
                            ),
                            style: TextStyle(
                              fontSize: 13.5,
                              color: p.primaryDark,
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
            if (widget.isGate)
              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                decoration: BoxDecoration(
                  color: p.surface,
                  border: Border(top: BorderSide(color: p.border)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setState(() => _accepted = !_accepted),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Checkbox(
                              value: _accepted,
                              onChanged: (v) =>
                                  setState(() => _accepted = v ?? false),
                            ),
                            Expanded(
                              child: Text(
                                context.tr(
                                  'আমি উপরের সতর্কবার্তাটি পড়েছি ও বুঝেছি এবং সম্মত আছি।',
                                  'I have read, understood, and agree to the disclaimer above.',
                                ),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: p.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _accepted ? _continue : null,
                        child: Text(
                          context.tr('অ্যাপ ব্যবহার শুরু করুন', 'Get Started'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
