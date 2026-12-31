import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/medication.dart';
import '../models/symptom_entry.dart';
import '../services/database_helper.dart';
import '../theme/app_theme.dart';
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
    final now = DateTime.now();
    final tipIndex = now.day % AppConstants.dailyTips.length;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              padding: EdgeInsets.all(2),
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
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppConstants.appNameBn,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    BnFormat.dateWithWeekday(now),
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
            tooltip: 'পিডিএফ রিপোর্ট',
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
                padding: EdgeInsets.fromLTRB(16, 12, 16, 28),
                children: [
                  _buildTodayHeroCard(p),
                  SizedBox(height: 18),
                  SectionHeader(title: 'দ্রুত সেবা'),
                  SizedBox(height: 10),
                  _buildQuickActions(p),
                  SizedBox(height: 20),
                  SectionHeader(
                    title: 'সাম্প্রতিক লক্ষণের ধারা',
                    actionLabel: 'সব দেখুন',
                    onAction: () => widget.onNavigateTab(1),
                  ),
                  SizedBox(height: 10),
                  _buildMiniTrendCard(p),
                  SizedBox(height: 20),
                  SectionHeader(
                    title: 'আজকের ওষুধের রিমাইন্ডার',
                    actionLabel: 'ব্যবস্থাপনা',
                    onAction: () => widget.onNavigateTab(3),
                  ),
                  SizedBox(height: 10),
                  _buildMedicationPreview(p),
                  SizedBox(height: 20),
                  _buildDailyTipCard(p, AppConstants.dailyTips[tipIndex]),
                  SizedBox(height: 16),
                  _buildStatsRow(p),
                  SizedBox(height: 16),
                  const DisclaimerBanner(),
                ],
              ),
      ),
    );
  }

  Widget _buildTodayHeroCard(AppPalette p) {
    final entry = _todayEntry;
    final isDark = context.isDarkMode;
    return Container(
      padding: EdgeInsets.all(18),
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
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.wifi_off_rounded, size: 14, color: Colors.white),
                    SizedBox(width: 5),
                    Text(
                      'অফলাইন সুরক্ষিত',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Spacer(),
              if (entry != null)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                    'গড়: ${BnFormat.decimal(entry.overallSeverity)} / ১০',
                    style: TextStyle(
                      color: p.forSeverity(entry.overallSeverity),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 14),
          if (entry == null) ...[
            Text(
              'আজকের ত্বকের অবস্থা কেমন?',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'মাত্র ৩০ সেকেন্ডে চুলকানি, লালচে ভাব ও আঁশ ওঠার তথ্য লিখে রাখুন।',
              style: TextStyle(
                fontSize: 13.5,
                color: p.heroSubtext,
                height: 1.4,
              ),
            ),
            SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: () => _openSymptomForm(),
              style: ElevatedButton.styleFrom(
                backgroundColor: isDark ? p.primary : Colors.white,
                foregroundColor: isDark ? p.onPrimary : AppColors.primaryDark,
                padding: EdgeInsets.symmetric(horizontal: 18, vertical: 11),
              ),
              icon: Icon(Icons.edit_note_rounded, size: 20),
              label: Text('আজকের লক্ষণ লিখুন'),
            ),
          ] else ...[
            Text(
              'আজকের লগ সম্পন্ন হয়েছে',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 10),
            Row(
              children: [
                _heroMetric(p, 'চুলকানি', entry.itch),
                _heroMetric(p, 'লালচে', entry.redness),
                _heroMetric(p, 'আঁশ', entry.scaling),
                _heroMetric(p, 'ব্যথা', entry.pain),
              ],
            ),
            SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _openSymptomForm(existing: entry),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: BorderSide(color: Colors.white.withValues(alpha: 0.65)),
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              ),
              icon: Icon(Icons.edit_outlined, size: 17),
              label: Text('তথ্য আপডেট করুন'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _heroMetric(AppPalette p, String label, int val) {
    return Expanded(
      child: Container(
        margin: EdgeInsets.only(right: 6),
        padding: EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              BnFormat.digits(val),
              style: TextStyle(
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

  Widget _buildQuickActions(AppPalette p) {
    return Column(
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.05,
          children: [
            _QuickActionTile(
              icon: Icons.bolt_outlined,
              color: p.severityModerate,
              bgColor: p.severityModerateBg,
              title: 'ট্রিগার ডায়েরি',
              subtitle: 'ফ্লেয়ার-আপ কারণ লিখুন',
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
              title: 'ছবি জার্নাল',
              subtitle: 'অগ্রগতি তুলনা করুন',
              onTap: () => widget.onNavigateTab(2),
            ),
            _QuickActionTile(
              icon: Icons.folder_shared_outlined,
              color: p.info,
              bgColor: p.infoBg,
              title: 'প্রেসক্রিপশন ভল্ট',
              subtitle: 'সুরক্ষিত কাগজপত্র',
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
              title: 'যত্ন নির্দেশিকা',
              subtitle: 'দৈনন্দিন পরামর্শ',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CareGuideScreen()),
                );
              },
            ),
          ],
        ),
        SizedBox(height: 10),
        _QuickActionTile(
          icon: Icons.tips_and_updates_outlined,
          color: p.accent,
          bgColor: p.accentLight,
          title: 'টিপস',
          subtitle: 'সবার টিপস ও ব্যক্তিগত নোট',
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

  Widget _buildMiniTrendCard(AppPalette p) {
    final sorted = List<SymptomEntry>.from(_recentSymptoms)
      ..sort((a, b) => a.date.compareTo(b.date));

    if (sorted.length < 2) {
      return Card(
        child: Padding(
          padding: EdgeInsets.all(18),
          child: Row(
            children: [
              Icon(Icons.show_chart_rounded, size: 36, color: p.primary),
              SizedBox(width: 14),
              Expanded(
                child: Text(
                  'গ্রাফ দেখার জন্য অন্তত ২ দিনের লক্ষণের তথ্য নথিভুক্ত করুন।',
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
        padding: EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          children: [
            Row(
              children: [
                Text(
                  'গত ${BnFormat.digits(sorted.length)}টি লগের গড়',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: p.textSecondary,
                  ),
                ),
                Spacer(),
                SeverityBadge(score: avg),
              ],
            ),
            SizedBox(height: 14),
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
                    topTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 5,
                        reservedSize: 28,
                        getTitlesWidget: (val, _) => Text(
                          BnFormat.digits(val.toInt()),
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
                            return SizedBox.shrink();
                          }
                          return Padding(
                            padding: EdgeInsets.only(top: 6),
                            child: Text(
                              BnFormat.dateShort(
                                BnFormat.parseIsoDate(sorted[idx].date),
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
                          '${BnFormat.dateShort(BnFormat.parseIsoDate(item.date))}\n${BnFormat.decimal(s.y)} / ১০',
                          TextStyle(
                            color: p.tooltipFg,
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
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

  Widget _buildMedicationPreview(AppPalette p) {
    if (_activeMeds.isEmpty) {
      return Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.alarm_add_outlined, color: p.textMuted, size: 28),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'কোনো সক্রিয় ওষুধের রিমাইন্ডার নেই। সময়মতো ওষুধ মনে রাখতে যোগ করুন।',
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
          padding: EdgeInsets.only(bottom: 8),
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
                '${med.type}${med.dosage.isEmpty ? "" : " • ${med.dosage}"}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: p.textSecondary),
              ),
              trailing: Container(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: p.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  BnFormat.time12(med.hour, med.minute),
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

  Widget _buildDailyTipCard(AppPalette p, String tip) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.primarySoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.primary.withValues(alpha: 0.22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: p.primaryLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.lightbulb_outline,
                color: p.primaryDark, size: 22),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'আজকের পরিচর্যা টিপস',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: p.primaryDark,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  tip,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: p.textPrimary,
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

  Widget _buildStatsRow(AppPalette p) {
    return Row(
      children: [
        _miniStat(p, 'লক্ষণ লগ', _counts['symptoms'] ?? 0),
        SizedBox(width: 8),
        _miniStat(p, 'ছবি', _counts['photos'] ?? 0),
        SizedBox(width: 8),
        _miniStat(p, 'ট্রিগার', _counts['triggers'] ?? 0),
        SizedBox(width: 8),
        _miniStat(p, 'প্রেসক্রিপশন', _counts['prescriptions'] ?? 0),
      ],
    );
  }

  Widget _miniStat(AppPalette p, String label, int count) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.border),
        ),
        child: Column(
          children: [
            Text(
              BnFormat.digits(count),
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
