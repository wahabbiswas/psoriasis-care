import 'package:flutter/material.dart';

import '../../models/trigger_entry.dart';
import '../../services/database_helper.dart';
import '../../theme/app_theme.dart';
import '../../utils/bengali_format.dart';
import '../../utils/constants.dart';
import '../../widgets/empty_state_card.dart';
import '../../widgets/severity_badge.dart';
import 'trigger_entry_form.dart';

class TriggerDiaryScreen extends StatefulWidget {
  const TriggerDiaryScreen({super.key});

  @override
  State<TriggerDiaryScreen> createState() => _TriggerDiaryScreenState();
}

class _TriggerDiaryScreenState extends State<TriggerDiaryScreen> {
  List<TriggerEntry> _allEntries = [];
  String _selectedCategory = 'সব';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await DatabaseHelper.instance.getTriggers();
    if (!mounted) return;
    setState(() {
      _allEntries = rows;
      _loading = false;
    });
  }

  List<TriggerEntry> get _filteredEntries {
    if (_selectedCategory == 'সব') return _allEntries;
    return _allEntries.where((e) => e.category == _selectedCategory).toList();
  }

  Future<void> _openForm({TriggerEntry? entry}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => TriggerEntryFormScreen(entry: entry)),
    );
    if (saved == true) await _load();
  }

  Future<void> _deleteEntry(TriggerEntry entry) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('ট্রিগার মুছে ফেলবেন?'),
        content: Text('"${entry.triggerName}" রেকর্ডটি মুছে ফেলা হবে।'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('বাতিল'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('মুছে ফেলুন', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (ok == true && entry.id != null) {
      await DatabaseHelper.instance.deleteTrigger(entry.id!);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ['সব', ...AppConstants.triggerCategories.keys];
    final items = _filteredEntries;

    return Scaffold(
      appBar: AppBar(title: Text('ট্রিগার ডায়েরি')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: Icon(Icons.add),
        label: Text('ট্রিগার লিখুন'),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 90),
              children: [
                if (_allEntries.isNotEmpty) ...[
                  _buildTopTriggersCard(),
                  SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: categories.map((cat) {
                        return Padding(
                          padding: EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(cat),
                            selected: _selectedCategory == cat,
                            onSelected: (_) =>
                                setState(() => _selectedCategory = cat),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  SizedBox(height: 14),
                ],
                if (items.isEmpty)
                  EmptyStateCard(
                    icon: Icons.bolt_outlined,
                    title: 'কোনো ট্রিগার নথিভুক্ত নেই',
                    subtitle:
                        'কোন খাবার, আবহাওয়া বা মানসিক চাপে আপনার সোরিয়াসিস বাড়ে তা লিখে রাখলে ভবিষ্যতে এড়িয়ে চলা সহজ হবে।',
                    actionLabel: 'প্রথম ট্রিগার যোগ করুন',
                    onAction: () => _openForm(),
                  )
                else
                  ...items.map((item) => Padding(
                        padding: EdgeInsets.only(bottom: 10),
                        child: Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => _openForm(entry: item),
                            child: Padding(
                              padding: EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.triggerName,
                                          style: TextStyle(
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                      SeverityBadge(
                                        score: item.flareIntensity.toDouble(),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => _deleteEntry(item),
                                        icon: Icon(Icons.delete_outline,
                                            size: 20,
                                            color: AppColors.textMuted),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    '${item.category} • ${BnFormat.dateFull(BnFormat.parseIsoDate(item.date))}${item.durationHours > 0 ? " • ${BnFormat.digits(item.durationHours)} ঘণ্টা" : ""}',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  if (item.notes.trim().isNotEmpty) ...[
                                    SizedBox(height: 6),
                                    Text(
                                      item.notes.trim(),
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      )),
              ],
            ),
    );
  }

  Widget _buildTopTriggersCard() {
    final counts = <String, int>{};
    for (final e in _allEntries) {
      counts[e.triggerName] = (counts[e.triggerName] ?? 0) + 1;
    }
    final top = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final shown = top.take(4).toList();
    final maxVal = shown.first.value.toDouble();

    return Card(
      child: Padding(
        padding: EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'সবচেয়ে বেশি দেখা ট্রিগারসমূহ',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDark,
              ),
            ),
            SizedBox(height: 12),
            ...shown.map((e) {
              return Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            e.key,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Text(
                          '${BnFormat.digits(e.value)} বার',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: e.value / maxVal,
                        minHeight: 8,
                        backgroundColor: AppColors.primaryLight,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(AppColors.primary),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
