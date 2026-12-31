import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../data/daily_tips_pack.dart';
import '../models/medication.dart';
import '../models/symptom_entry.dart';
import '../services/database_helper.dart';
import '../theme/app_theme.dart';
import '../utils/app_strings.dart';
import '../utils/bengali_format.dart';
import '../utils/constants.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/section_header.dart';
import '../widgets/severity_badge.dart';
import 'export/pdf_export_screen.dart';
import 'guide/care_guide_screen.dart';
import 'prescriptions/prescription_vault_screen.dart';
import 'symptoms/symptom_entry_form.dart';
import 'tips/tips_screen.dart';
import 'triggers/trigger_diary_screen.dart';

class DashboardScreen extends StatefulWidget {
  final ValueChanged<int> onNavigateTab;

  const DashboardScreen({super.key, required this.onNavigateTab});

  @override
  State<DashboardScreen> createState() => DashboardScreenState();
}

class DashboardScreenState extends State<DashboardScreen> {
  bool _loading = true;
  SymptomEntry? _todayEntry;
  List<SymptomEntry> _recentSymptoms = [];
  List<Medication> _activeMeds = [];
  Map<String, int> _counts = {};

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    final todayIso = BnFormat.dateIso(DateTime.now());
    final weekAgo = DateTime.now().subtract(Duration(days: 13));
    final today = await DatabaseHelper.instance.getSymptomByDate(todayIso);
    final recent = await DatabaseHelper.instance.getSymptoms(
      fromDate: BnFormat.dateIso(weekAgo),
    );
    final meds = await DatabaseHelper.instance.getMedications(activeOnly: true);
    final counts = await DatabaseHelper.instance.getRecordCounts();

    if (!mounted) return;
    setState(() {
      _todayEntry = today;
      _recentSymptoms = recent;
      _activeMeds = meds;
      _counts = counts;
      _loading = false;
    });
  }

  Future<void> _openSymptomForm({SymptomEntry? existing}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => SymptomEntryFormScreen(entry: existing),
      ),
    );
    if (saved == true) {
      await reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final en = context.isEnglish;
    final now = DateTime.now();
    final todayTip = DailyTipsPack.getTodayTip(date: now);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.border),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  AppConstants.appLogoAsset,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppText.appName(isEnglish: en),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    AppText.dateWithWeekday(now, isEnglish: en),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400,
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: context.tr('পিডিএফ রিপোর্ট', 'PDF Report'),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PdfExportScreen()),
              );
            },
            icon: Icon(Icons.picture_as_pdf_outlined, color: p.primary),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: p.primary,
        backgroundColor: p.surfaceElevated,
        onRefresh: reload,
        child: _loading
            ? Center(child: CircularProgressIndicator(color: p.primary))
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                children: [
                  _buildTodayHeroCard(p, en),
                  const SizedBox(height: 18),
                  SectionHeader(title: context.tr('দ্রুত সেবা', 'Quick Actions')),
                  const SizedBox(height: 10),
                  _buildQuickActions(p, en),
                  const SizedBox(height: 20),
                  SectionHeader(
                    title: context.tr(
                      'সাম্প্রতিক লক্ষণের ধারা',
                      'Recent Symptom Trend',
                    ),
                    actionLabel: context.tr('সব দেখুন', 'See All'),
                    onAction: () => widget.onNavigateTab(1),
                  ),
                  const SizedBox(height: 10),
                  _buildMiniTrendCard(p, en),
                  const SizedBox(height: 20),
                  SectionHeader(
                    title: context.tr(
                      'আজকের ওষুধের রিমাইন্ডার',
                      "Today's Medication Reminders",
                    ),
                    actionLabel: context.tr('ব্যবস্থাপনা', 'Manage'),
                    onAction: () => widget.onNavigateTab(3),
                  ),
                  const SizedBox(height: 10),
                  _buildMedicationPreview(p, en),
                  const SizedBox(height: 20),
                  _buildDailyTipCard(
                    p,
                    en,
                    todayTip.localizedTitle(en),
                    todayTip.localizedBody(en),
                  ),
                  const SizedBox(height: 16),
                  _buildStatsRow(p, en),
                  const SizedBox(height: 16),
                  const DisclaimerBanner(),
                ],
              ),
      ),
    );
  }

  Widget _buildTodayHeroCard(AppPalette p, bool en) {
    final entry = _todayEntry;
    final isDark = context.isDarkMode;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [p.heroStart, p.heroEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.wifi_off_rounded,
                        size: 14, color: Colors.white),
                    const SizedBox(width: 5),
                    Text(
                      context.tr('অফলাইন সুরক্ষিত', 'Offline Protected'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (entry != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDark ? p.surfaceElevated : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: isDark
                        ? Border.all(
                            color: p
                                .forSeverity(entry.overallSeverity)
                                .withValues(alpha: 0.45),
                          )
                        : null,
                  ),
                  child: Text(
                    en
                        ? 'Avg: ${AppText.decimal(entry.overallSeverity, isEnglish: true)} / 10'
                        : 'গড়: ${BnFormat.decimal(entry.overallSeverity)} / ১০',
                    style: TextStyle(
                      color: p.forSeverity(entry.overallSeverity),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (entry == null) ...[
            Text(
              context.tr(
                'আজকের ত্বকের অবস্থা কেমন?',
                'How is your skin today?',
              ),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              context.tr(
                'মাত্র ৩০ সেকেন্ডে চুলকানি, লালচে ভাব ও আঁশ ওঠার তথ্য লিখে রাখুন।',
                'Log itch, redness, and scaling in just 30 seconds.',
              ),
              style: TextStyle(
                fontSize: 13.5,
                color: p.heroSubtext,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: () => _openSymptomForm(),
              style: ElevatedButton.styleFrom(
                backgroundColor: isDark ? p.primary : Colors.white,
                foregroundColor: isDark ? p.onPrimary : AppColors.primaryDark,
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
              ),
              icon: const Icon(Icons.edit_note_rounded, size: 20),
              label: Text(
                context.tr('আজকের লক্ষণ লিখুন', "Log Today's Symptoms"),
              ),
            ),
          ] else ...[
            Text(
              context.tr(
                'আজকের লগ সম্পন্ন হয়েছে',
                "Today's log is complete",
              ),
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _heroMetric(p, en, context.tr('চুলকানি', 'Itch'), entry.itch),
                _heroMetric(
                    p, en, context.tr('লালচে', 'Redness'), entry.redness),
                _heroMetric(p, en, context.tr('আঁশ', 'Scaling'), entry.scaling),
                _heroMetric(p, en, context.tr('ব্যথা', 'Pain'), entry.pain),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _openSymptomForm(existing: entry),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: BorderSide(color: Colors.white.withValues(alpha: 0.65)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              ),
              icon: const Icon(Icons.edit_outlined, size: 17),
              label: Text(context.tr('তথ্য আপডেট করুন', 'Update Log')),
            ),
          ],
        ],
      ),
    );
  }

  Widget _heroMetric(AppPalette p, bool en, String label, int val) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              AppText.digits(val, isEnglish: en),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            Text(
              label,
              style: TextStyle(fontSize: 11.5, color: p.heroSubtext),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions(AppPalette p, bool en) {
    return Column(
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.05,
          children: [
            _QuickActionTile(
              icon: Icons.bolt_outlined,
              color: p.severityModerate,
              bgColor: p.severityModerateBg,
              title: context.tr('ট্রিগার ডায়েরি', 'Trigger Diary'),
              subtitle: context.tr('ফ্লেয়ার-আপ কারণ লিখুন', 'Log flare triggers'),
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const TriggerDiaryScreen()),
                );
                reload();
              },
            ),
            _QuickActionTile(
              icon: Icons.camera_alt_outlined,
              color: p.primary,
              bgColor: p.primaryLight,
              title: context.tr('ছবি জার্নাল', 'Photo Journal'),
              subtitle: context.tr('অগ্রগতি তুলনা করুন', 'Compare progress'),
              onTap: () => widget.onNavigateTab(2),
            ),
            _QuickActionTile(
              icon: Icons.folder_shared_outlined,
              color: p.info,
              bgColor: p.infoBg,
              title: context.tr('প্রেসক্রিপশন ভল্ট', 'Prescription Vault'),
              subtitle: context.tr('সুরক্ষিত কাগজপত্র', 'Saved records'),
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const PrescriptionVaultScreen(),
                  ),
                );
                reload();
              },
            ),
            _QuickActionTile(
              icon: Icons.menu_book_outlined,
              color: p.severityLow,
              bgColor: p.severityLowBg,
              title: context.tr('যত্ন নির্দেশিকা', 'Care Guide'),
              subtitle: context.tr('দৈনন্দিন পরামর্শ', 'Daily guidance'),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CareGuideScreen()),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 10),
        _QuickActionTile(
          icon: Icons.tips_and_updates_outlined,
          color: p.accent,
          bgColor: p.accentLight,
          title: context.tr('টিপস', 'Tips'),
          subtitle: context.tr(
            'সবার টিপস ও ব্যক্তিগত নোট',
            'Daily tips & personal notes',
          ),
          trailing: Icon(Icons.chevron_right_rounded, color: p.textMuted),
          onTap: () async {
            await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => TipsScreen(onNotesChanged: reload),
              ),
            );
            reload();
          },
        ),
      ],
    );
  }

  Widget _buildMiniTrendCard(AppPalette p, bool en) {
    final sorted = List<SymptomEntry>.from(_recentSymptoms)
      ..sort((a, b) => a.date.compareTo(b.date));

    if (sorted.length < 2) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Icon(Icons.show_chart_rounded, size: 36, color: p.primary),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  context.tr(
                    'গ্রাফ দেখার জন্য অন্তত ২ দিনের লক্ষণের তথ্য নথিভুক্ত করুন।',
                    'Log symptoms for at least 2 days to see your trend chart.',
                  ),
                  style: TextStyle(
                    fontSize: 13.5,
                    color: p.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final spots = <FlSpot>[];
    for (int i = 0; i < sorted.length; i++) {
      spots.add(FlSpot(i.toDouble(), sorted[i].overallSeverity));
    }
    final avg =
        sorted.map((e) => e.overallSeverity).reduce((a, b) => a + b) /
            sorted.length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          children: [
            Row(
              children: [
                Text(
                  en
                      ? 'Avg of last ${sorted.length} logs'
                      : 'গত ${BnFormat.digits(sorted.length)}টি লগের গড়',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: p.textSecondary,
                  ),
                ),
                const Spacer(),
                SeverityBadge(score: avg),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 150,
              child: LineChart(
                LineChartData(
                  minY: 0,
                  maxY: 10,
                  gridData: FlGridData(
                    show: true,
                    horizontalInterval: 5,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: p.border,
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 5,
                        reservedSize: 28,
                        getTitlesWidget: (val, _) => Text(
                          AppText.digits(val.toInt(), isEnglish: en),
                          style: TextStyle(
                            fontSize: 11.5,
                            color: p.textMuted,
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 24,
                        interval: (sorted.length > 4)
                            ? (sorted.length / 3).floorToDouble()
                            : 1,
                        getTitlesWidget: (val, _) {
                          final idx = val.toInt();
                          if (idx < 0 || idx >= sorted.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              AppText.dateShort(
                                BnFormat.parseIsoDate(sorted[idx].date),
                                isEnglish: en,
                              ),
                              style: TextStyle(
                                fontSize: 10.5,
                                color: p.textMuted,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (_) => p.tooltipBg,
                      tooltipRoundedRadius: 10,
                      getTooltipItems: (touchedSpots) => touchedSpots.map((s) {
                        final item = sorted[s.x.toInt()];
                        return LineTooltipItem(
                          en
                              ? '${AppText.dateShort(BnFormat.parseIsoDate(item.date), isEnglish: true)}\n${AppText.decimal(s.y, isEnglish: true)} / 10'
                              : '${BnFormat.dateShort(BnFormat.parseIsoDate(item.date))}\n${BnFormat.decimal(s.y)} / ১০',
                          TextStyle(
                            color: p.tooltipFg,
                            fontFamily: AppTheme.fontFamilyFor(en ? 'en' : 'bn'),
                            fontFamilyFallback:
                                AppTheme.fontFamilyFallbackFor(en ? 'en' : 'bn'),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            height: 1.48,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      preventCurveOverShooting: true,
                      color: p.primary,
                      barWidth: 3,
                      dotData: FlDotData(
                        show: sorted.length <= 10,
                        getDotPainter: (spot, percent, bar, index) =>
                            FlDotCirclePainter(
                          radius: 3.5,
                          color: p.primary,
                          strokeWidth: 1.5,
                          strokeColor: p.surface,
                        ),
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        color: p.primary.withValues(alpha: 0.14),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMedicationPreview(AppPalette p, bool en) {
    if (_activeMeds.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.alarm_add_outlined, color: p.textMuted, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  context.tr(
                    'কোনো সক্রিয় ওষুধের রিমাইন্ডার নেই। সময়মতো ওষুধ মনে রাখতে যোগ করুন।',
                    'No active medication reminders. Add one to stay on schedule.',
                  ),
                  style: TextStyle(
                    fontSize: 13.5,
                    color: p.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: _activeMeds.take(3).map((med) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Card(
            child: ListTile(
              leading: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: p.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.medication_outlined, color: p.primaryDark),
              ),
              title: Text(
                med.name,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  color: p.textPrimary,
                ),
              ),
              subtitle: Text(
                '${AppText.medTypeLabel(med.type, isEnglish: en)}${med.dosage.isEmpty ? "" : " • ${med.dosage}"}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: p.textSecondary),
              ),
              trailing: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: p.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  AppText.time12(med.hour, med.minute, isEnglish: en),
                  style: TextStyle(
                    color: p.primaryDark,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDailyTipCard(
    AppPalette p,
    bool en,
    String tipTitle,
    String tipBody,
  ) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => TipsScreen(onNotesChanged: reload),
          ),
        );
        reload();
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: p.primarySoft,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.primary.withValues(alpha: 0.24)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: p.primaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.auto_awesome_outlined,
                  color: p.primaryDark, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.tr('আজকের টিপস', "Today's Tip"),
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: p.primaryDark,
                            height: 1.48,
                          ),
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded,
                          size: 18, color: p.primaryDark),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    tipTitle,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                      height: 1.48,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    tipBody,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: p.textSecondary,
                      height: 1.52,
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

  Widget _buildStatsRow(AppPalette p, bool en) {
    return Row(
      children: [
        _miniStat(p, en, context.tr('লক্ষণ লগ', 'Logs'),
            _counts['symptoms'] ?? 0),
        const SizedBox(width: 8),
        _miniStat(p, en, context.tr('ছবি', 'Photos'), _counts['photos'] ?? 0),
        const SizedBox(width: 8),
        _miniStat(
            p, en, context.tr('ট্রিগার', 'Triggers'), _counts['triggers'] ?? 0),
        const SizedBox(width: 8),
        _miniStat(
            p, en, context.tr('প্রেসক্রিপশন', 'Rx'), _counts['prescriptions'] ?? 0),
      ],
    );
  }

  Widget _miniStat(AppPalette p, bool en, String label, int count) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.border),
        ),
        child: Column(
          children: [
            Text(
              AppText.digits(count, isEnglish: en),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: p.primary,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                color: p.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color bgColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  const _QuickActionTile({
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: p.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                SizedBox(width: 6),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
