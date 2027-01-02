import 'package:flutter/material.dart';

import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../utils/constants.dart';

/// Compact bottom sheet allowing the user to pick only `বাংলা (bn)` or
/// `English (en)`. Saves immediately to Hive on selection.
class LanguagePickerSheet extends StatelessWidget {
  final bool isFirstLaunch;

  const LanguagePickerSheet({
    super.key,
    this.isFirstLaunch = false,
  });

  static Future<String?> show(
    BuildContext context, {
    bool isFirstLaunch = false,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isDismissible: !isFirstLaunch,
      enableDrag: !isFirstLaunch,
      showDragHandle: !isFirstLaunch,
      builder: (_) => PopScope(
        canPop: !isFirstLaunch,
        child: LanguagePickerSheet(isFirstLaunch: isFirstLaunch),
      ),
    );
  }

  Future<void> _select(BuildContext context, String code) async {
    await SettingsService.instance.setLanguage(code);
    if (context.mounted) {
      Navigator.of(context).pop(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final hasSaved = SettingsService.instance.hasSavedLanguage;
    final current = SettingsService.instance.languageCode;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          isFirstLaunch ? 20 : 4,
          20,
          20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
                        'ভাষা নির্বাচন করুন / Choose Language',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${AppConstants.appNameBn} • ${AppConstants.appNameEn}',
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
            const SizedBox(height: 16),
            _LanguageOptionTile(
              title: 'বাংলা',
              subtitle: 'Bengali (bn)',
              selected: hasSaved && current == 'bn',
              onTap: () => _select(context, 'bn'),
            ),
            const SizedBox(height: 10),
            _LanguageOptionTile(
              title: 'English',
              subtitle: 'English (en)',
              selected: hasSaved && current == 'en',
              onTap: () => _select(context, 'en'),
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageOptionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _LanguageOptionTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: selected ? p.primaryLight : p.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? p.primary : p.border,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: selected ? p.primaryDark : p.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? p.primary : p.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
