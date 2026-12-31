import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../models/symptom_entry.dart';
import '../../services/database_helper.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_strings.dart';
import '../../utils/bengali_format.dart';
import '../../widgets/empty_state_card.dart';
import '../../widgets/severity_badge.dart';
import 'symptom_entry_form.dart';

class SymptomTrackerScreen extends StatefulWidget {
  final VoidCallback? onDataChanged;

  const SymptomTrackerScreen({super.key, this.onDataChanged});

  @override
  State<SymptomTrackerScreen> createState() => _SymptomTrackerScreenState();
}

class _SymptomTrackerScreenState extends State<SymptomTrackerScreen> {
  List<SymptomEntry> _entries = [];
  bool _loading = true;
  int _chartMetric = 0; // 0=avg, 1=itch, 2=redness, 3=scaling

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await DatabaseHelper.instance.getSymptoms();
    if (!mounted) return;
    setState(() {
      _entries = rows;
      _loading = false;
    });
  }

  Future<void> _openForm({SymptomEntry? entry}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => SymptomEntryFormScreen(entry: entry),
      ),
    );
    if (saved == true) {
      await _load();
      widget.onDataChanged?.call();
    }
  }

  Future<void> _deleteEntry(SymptomEntry entry) async {
    final p = context.palette;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final isEn = ctx.isEnglish;
        final dateStr = AppText.dateFull(
          BnFormat.parseIsoDate(entry.date),
          isEnglish: isEn,
        );
        return AlertDialog(
          title: Text(ctx.tr('এন্ট্রি মুছে ফেলবেন?', 'Delete entry?')),
          content: Text(
            ctx.tr(
              '$dateStr-এর লক্ষণের রেকর্ডটি স্থায়ীভাবে মুছে যাবে।',
              'The symptom log from $dateStr will be permanently deleted.',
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
        );
      },
    );
    if (confirm == true && entry.id != null) {
      await DatabaseHelper.instance.deleteSymptom(entry.id!);
      await _load();
      widget.onDataChanged?.call();
    }
  }

  double _metricValue(SymptomEntry e) {
    switch (_chartMetric) {
      case 1:
        return e.itch.toDouble();
      case 2:
        return e.redness.toDouble();
      case 3:
        return e.scaling.toDouble();
      default:
        return e.overallSeverity;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isEn = context.isEnglish;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('দৈনিক লক্ষণ ট্র্যাকার', 'Daily Symptom Tracker')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: Text(context.tr('লক্ষণ লিখুন', 'Log Symptoms')),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: p.primary))
          : RefreshIndicator(
              color: p.primary,
              backgroundColor: p.surfaceElevated,
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                children: [
                  if (_entries.isEmpty)
                    EmptyStateCard(
                      icon: Icons.monitor_heart_outlined,
                      title: context.tr(
                        'এখনো কোনো লক্ষণের তথ্য নেই',
                        'No symptom logs yet',
                      ),
                      subtitle: context.tr(
                        'প্রতিদিন চুলকানি, লালচে ভাব, আঁশ ওঠা ও ঘুমের তথ্য লিখলে এখানে আপনার অগ্রগতির গ্রাফ দেখতে পারবেন।',
                        'Log daily itch, redness, scaling, and sleep to track trends and progress over time.',
                      ),
                      actionLabel: context.tr(
                        'প্রথম লগ যোগ করুন',
                        'Add first log',
                      ),
                      onAction: () => _openForm(),
                    )
                  else ...[
                    _buildSummaryStrip(p, isEn),
                    const SizedBox(height: 14),
                    _buildChartCard(p, isEn),
                    const SizedBox(height: 18),
                    Text(
                      context.tr(
                        'পূর্বের রেকর্ডসমূহ (${AppText.digits(_entries.length, isEnglish: false)}টি)',
                        'Past records (${_entries.length})',
                      ),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ..._entries.map((entry) => _buildEntryCard(p, entry, isEn)),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildSummaryStrip(AppPalette p, bool isEn) {
    final subset = _entries.take(7).toList();
    final avgOverall =
        subset.map((e) => e.overallSeverity).reduce((a, b) => a + b) /
            subset.length;
    final avgItch =
        subset.map((e) => e.itch).reduce((a, b) => a + b) / subset.length;
    final avgSleep =
        subset.map((e) => e.sleepQuality).reduce((a, b) => a + b) /
            subset.length;

    return Row(
      children: [
        _statBox(
          p,
          context.tr('গড় তীব্রতা', 'Avg Severity'),
          AppText.decimal(avgOverall, isEnglish: isEn),
          p.forSeverity(avgOverall),
          isEn,
        ),
        const SizedBox(width: 8),
        _statBox(
          p,
          context.tr('গড় চুলকানি', 'Avg Itch'),
          AppText.decimal(avgItch, isEnglish: isEn),
          p.primary,
          isEn,
        ),
        const SizedBox(width: 8),
        _statBox(
          p,
          context.tr('ঘুমের মান', 'Sleep Quality'),
          AppText.decimal(avgSleep, isEnglish: isEn),
          p.severityLow,
          isEn,
        ),
      ],
    );
  }

  Widget _statBox(
    AppPalette p,
    String label,
    String val,
    Color color,
    bool isEn,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.border),
        ),
        child: Column(
          children: [
            Text(
              isEn ? '$val / 10' : '$val / ১০',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(fontSize: 12, color: p.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChartCard(AppPalette p, bool isEn) {
    final sorted = List<SymptomEntry>.from(_entries)
      ..sort((a, b) => a.date.compareTo(b.date));
    final recent =
        sorted.length > 14 ? sorted.sublist(sorted.length - 14) : sorted;

    final labels = isEn
        ? const ['Overall', 'Itch', 'Redness', 'Scaling']
        : const ['সামগ্রিক', 'চুলকানি', 'লালচে', 'আঁশ'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(labels.length, (i) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(labels[i]),
                      selected: _chartMetric == i,
                      onSelected: (_) => setState(() => _chartMetric = i),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 14),
            if (recent.length < 2)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Center(
                  child: Text(
                    context.tr(
                      'গ্রাফ তৈরির জন্য কমপক্ষে ২টি লগ প্রয়োজন।',
                      'Add at least 2 logs to see a trend chart.',
                    ),
                    style: TextStyle(color: p.textSecondary),
                  ),
                ),
              )
            else
              SizedBox(
                height: 170,
                child: LineChart(
                  LineChartData(
                    minY: 0,
                    maxY: 10,
                    gridData: FlGridData(
                      show: true,
                      horizontalInterval: 2.5,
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
                          getTitlesWidget: (v, _) => Text(
                            AppText.digits(v.toInt(), isEnglish: isEn),
                            style: TextStyle(
                              fontSize: 11,
                              color: p.textMuted,
                            ),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 24,
                          interval: recent.length > 5
                              ? (recent.length / 4).floorToDouble()
                              : 1,
                          getTitlesWidget: (v, _) {
                            final idx = v.toInt();
                            if (idx < 0 || idx >= recent.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                AppText.dateShort(
                                  BnFormat.parseIsoDate(recent[idx].date),
                                  isEnglish: isEn,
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
                        getTooltipItems: (spots) => spots.map((s) {
                          final item = recent[s.x.toInt()];
                          final dateTxt = AppText.dateShort(
                            BnFormat.parseIsoDate(item.date),
                            isEnglish: isEn,
                          );
                          final scoreTxt =
                              AppText.decimal(s.y, isEnglish: isEn);
                          return LineTooltipItem(
                            isEn
                                ? '$dateTxt\n$scoreTxt / 10'
                                : '$dateTxt\n$scoreTxt / ১০',
                            TextStyle(
                              fontFamily:
                                  AppTheme.fontFamilyFor(isEn ? 'en' : 'bn'),
                              fontFamilyFallback:
                                  AppTheme.fontFamilyFallbackFor(
                                isEn ? 'en' : 'bn',
                              ),
                              color: p.tooltipFg,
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
                        spots: List.generate(
                          recent.length,
                          (i) => FlSpot(i.toDouble(), _metricValue(recent[i])),
                        ),
                        isCurved: true,
                        preventCurveOverShooting: true,
                        color: p.primary,
                        barWidth: 3,
                        dotData: FlDotData(
                          show: true,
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

  Widget _buildEntryCard(AppPalette p, SymptomEntry entry, bool isEn) {
    final dt = BnFormat.parseIsoDate(entry.date);
    final areas = entry.affectedAreas
        .map((a) => AppText.bodyAreaLabel(a, isEnglish: isEn))
        .join(', ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openForm(entry: entry),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppText.dateWithWeekday(dt, isEnglish: isEn),
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                          Text(
                            AppText.relativeDate(dt, isEnglish: isEn),
                            style: TextStyle(
                              fontSize: 12,
                              color: p.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SeverityBadge(score: entry.overallSeverity),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: context.tr('মুছে ফেলুন', 'Delete'),
                      icon: Icon(Icons.delete_outline,
                          color: p.textMuted, size: 20),
                      onPressed: () => _deleteEntry(entry),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _miniChip(p, context.tr('চুলকানি', 'Itch'), entry.itch, isEn),
                    const SizedBox(width: 6),
                    _miniChip(
                        p, context.tr('লালচে', 'Redness'), entry.redness, isEn),
                    const SizedBox(width: 6),
                    _miniChip(
                        p, context.tr('আঁশ', 'Scaling'), entry.scaling, isEn),
                    const SizedBox(width: 6),
                    _miniChip(p, context.tr('ব্যথা', 'Pain'), entry.pain, isEn),
                  ],
                ),
                if (entry.affectedAreas.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    context.tr('স্থান: $areas', 'Areas: $areas'),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: p.textSecondary,
                    ),
                  ),
                ],
                if (entry.notes.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    entry.notes.trim(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: p.textPrimary,
                      fontStyle: FontStyle.normal,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _miniChip(AppPalette p, String label, int val, bool isEn) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 5),
        decoration: BoxDecoration(
          color: p.primarySoft,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(
              AppText.digits(val, isEnglish: isEn),
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: p.primaryDark,
              ),
            ),
            Text(
              label,
              style: TextStyle(fontSize: 10.5, color: p.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
