import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../models/symptom_entry.dart';
import '../../services/database_helper.dart';
import '../../theme/app_theme.dart';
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
  int _chartMetric = 0; // 0=গড়, 1=চুলকানি, 2=লালচে, 3=আঁশ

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
      builder: (ctx) => AlertDialog(
        title: Text('এন্ট্রি মুছে ফেলবেন?'),
        content: Text(
          '${BnFormat.dateFull(BnFormat.parseIsoDate(entry.date))}-এর লক্ষণের রেকর্ডটি স্থায়ীভাবে মুছে যাবে।',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('বাতিল'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('মুছে ফেলুন', style: TextStyle(color: p.danger)),
          ),
        ],
      ),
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
    return Scaffold(
      appBar: AppBar(
        title: Text('দৈনিক লক্ষণ ট্র্যাকার'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: Icon(Icons.add),
        label: Text('লক্ষণ লিখুন'),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: p.primary))
          : RefreshIndicator(
              color: p.primary,
              backgroundColor: p.surfaceElevated,
              onRefresh: _load,
              child: ListView(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 90),
                children: [
                  if (_entries.isEmpty)
                    EmptyStateCard(
                      icon: Icons.monitor_heart_outlined,
                      title: 'এখনো কোনো লক্ষণের তথ্য নেই',
                      subtitle:
                          'প্রতিদিন চুলকানি, লালচে ভাব, আঁশ ওঠা ও ঘুমের তথ্য লিখলে এখানে আপনার অগ্রগতির গ্রাফ দেখতে পারবেন।',
                      actionLabel: 'প্রথম লগ যোগ করুন',
                      onAction: () => _openForm(),
                    )
                  else ...[
                    _buildSummaryStrip(p),
                    SizedBox(height: 14),
                    _buildChartCard(p),
                    SizedBox(height: 18),
                    Text(
                      'পূর্বের রেকর্ডসমূহ (${BnFormat.digits(_entries.length)}টি)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    SizedBox(height: 10),
                    ..._entries.map((entry) => _buildEntryCard(p, entry)),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildSummaryStrip(AppPalette p) {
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
          'গড় তীব্রতা',
          BnFormat.decimal(avgOverall),
          p.forSeverity(avgOverall),
        ),
        SizedBox(width: 8),
        _statBox(p, 'গড় চুলকানি', BnFormat.decimal(avgItch), p.primary),
        SizedBox(width: 8),
        _statBox(p, 'ঘুমের মান', BnFormat.decimal(avgSleep), p.severityLow),
      ],
    );
  }

  Widget _statBox(AppPalette p, String label, String val, Color color) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.border),
        ),
        child: Column(
          children: [
            Text(
              '$val / ১০',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(fontSize: 12, color: p.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChartCard(AppPalette p) {
    final sorted = List<SymptomEntry>.from(_entries)
      ..sort((a, b) => a.date.compareTo(b.date));
    final recent =
        sorted.length > 14 ? sorted.sublist(sorted.length - 14) : sorted;

    final labels = ['সামগ্রিক', 'চুলকানি', 'লালচে', 'আঁশ'];

    return Card(
      child: Padding(
        padding: EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(labels.length, (i) {
                  return Padding(
                    padding: EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(labels[i]),
                      selected: _chartMetric == i,
                      onSelected: (_) => setState(() => _chartMetric = i),
                    ),
                  );
                }),
              ),
            ),
            SizedBox(height: 14),
            if (recent.length < 2)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(
                  child: Text(
                    'গ্রাফ তৈরির জন্য কমপক্ষে ২টি লগ প্রয়োজন।',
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
                      topTitles: AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      rightTitles: AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: 5,
                          reservedSize: 28,
                          getTitlesWidget: (v, _) => Text(
                            BnFormat.digits(v.toInt()),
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
                              return SizedBox.shrink();
                            }
                            return Padding(
                              padding: EdgeInsets.only(top: 6),
                              child: Text(
                                BnFormat.dateShort(
                                  BnFormat.parseIsoDate(recent[idx].date),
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
                          return LineTooltipItem(
                            '${BnFormat.dateShort(BnFormat.parseIsoDate(item.date))}\n${BnFormat.decimal(s.y)} / ১০',
                            TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              color: p.tooltipFg,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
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

  Widget _buildEntryCard(AppPalette p, SymptomEntry entry) {
    final dt = BnFormat.parseIsoDate(entry.date);
    return Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openForm(entry: entry),
          child: Padding(
            padding: EdgeInsets.all(14),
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
                            BnFormat.dateWithWeekday(dt),
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                          Text(
                            BnFormat.relativeDate(dt),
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
                      tooltip: 'মুছে ফেলুন',
                      icon: Icon(Icons.delete_outline,
                          color: p.textMuted, size: 20),
                      onPressed: () => _deleteEntry(entry),
                    ),
                  ],
                ),
                SizedBox(height: 10),
                Row(
                  children: [
                    _miniChip(p, 'চুলকানি', entry.itch),
                    SizedBox(width: 6),
                    _miniChip(p, 'লালচে', entry.redness),
                    SizedBox(width: 6),
                    _miniChip(p, 'আঁশ', entry.scaling),
                    SizedBox(width: 6),
                    _miniChip(p, 'ব্যথা', entry.pain),
                  ],
                ),
                if (entry.affectedAreas.isNotEmpty) ...[
                  SizedBox(height: 8),
                  Text(
                    'স্থান: ${entry.affectedAreas.join(', ')}',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: p.textSecondary,
                    ),
                  ),
                ],
                if (entry.notes.trim().isNotEmpty) ...[
                  SizedBox(height: 4),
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

  Widget _miniChip(AppPalette p, String label, int val) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 5),
        decoration: BoxDecoration(
          color: p.primarySoft,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(
              BnFormat.digits(val),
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
