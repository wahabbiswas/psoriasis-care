import 'package:flutter/material.dart';

import '../../models/trigger_entry.dart';
import '../../services/database_helper.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_strings.dart';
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
    final p = context.palette;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('ট্রিগার মুছে ফেলবেন?', 'Delete trigger?')),
        content: Text(
          ctx.tr(
            '"${entry.triggerName}" রেকর্ডটি মুছে ফেলা হবে।',
            '"${entry.triggerName}" will be permanently deleted.',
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
      ),
    );
    if (ok == true && entry.id != null) {
      await DatabaseHelper.instance.deleteTrigger(entry.id!);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isEn = context.isEnglish;
    final categories = ['সব', ...AppConstants.triggerCategories.keys];
    final items = _filteredEntries;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('ট্রিগার ডায়েরি', 'Trigger Diary'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: Text(context.tr('ট্রিগার লিখুন', 'Log Trigger')),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: p.primary))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              children: [
                if (_allEntries.isNotEmpty) ...[
                  _buildTopTriggersCard(p, isEn),
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: categories.map((cat) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(
                              AppText.triggerCategoryLabel(
                                cat,
                                isEnglish: isEn,
                              ),
                            ),
                            selected: _selectedCategory == cat,
                            onSelected: (_) =>
                                setState(() => _selectedCategory = cat),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                if (items.isEmpty)
                  EmptyStateCard(
                    icon: Icons.bolt_outlined,
                    title: context.tr(
                      'কোনো ট্রিগার নথিভুক্ত নেই',
                      'No triggers recorded yet',
                    ),
                    subtitle: context.tr(
                      'কোন খাবার, আবহাওয়া বা মানসিক চাপে আপনার সোরিয়াসিস বাড়ে তা লিখে রাখলে ভবিষ্যতে এড়িয়ে চলা সহজ হবে।',
                      'Log foods, weather, or stress that trigger flare-ups so they are easier to avoid.',
                    ),
                    actionLabel: context.tr(
                      'প্রথম ট্রিগার যোগ করুন',
                      'Add first trigger',
                    ),
                    onAction: () => _openForm(),
                  )
                else
                  ...items.map((item) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => _openForm(entry: item),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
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
                                            color: p.textPrimary,
                                          ),
                                        ),
                                      ),
                                      SeverityBadge(
                                        score: item.flareIntensity.toDouble(),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        tooltip:
                                            context.tr('মুছে ফেলুন', 'Delete'),
                                        onPressed: () => _deleteEntry(item),
                                        icon: Icon(Icons.delete_outline,
                                            size: 20, color: p.textMuted),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${AppText.triggerCategoryLabel(item.category, isEnglish: isEn)} • ${AppText.dateFull(BnFormat.parseIsoDate(item.date), isEnglish: isEn)}${item.durationHours > 0 ? (isEn ? " • ${item.durationHours}h" : " • ${AppText.digits(item.durationHours, isEnglish: false)} ঘণ্টা") : ""}',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: p.textSecondary,
                                    ),
                                  ),
                                  if (item.notes.trim().isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      item.notes.trim(),
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        color: p.textPrimary,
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

  Widget _buildTopTriggersCard(AppPalette p, bool isEn) {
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
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr('সবচেয়ে বেশি দেখা ট্রিগারসমূহ', 'Most Frequent Triggers'),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: p.primaryDark,
              ),
            ),
            const SizedBox(height: 12),
            ...shown.map((e) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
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
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          isEn
                              ? '${e.value}x'
                              : '${AppText.digits(e.value, isEnglish: false)} বার',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: p.primaryDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: e.value / maxVal,
                        minHeight: 8,
                        backgroundColor: p.primaryLight,
                        valueColor: AlwaysStoppedAnimation<Color>(p.primary),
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
