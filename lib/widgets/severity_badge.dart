import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/app_strings.dart';

class SeverityBadge extends StatelessWidget {
  final double score;
  final bool showNumber;

  const SeverityBadge({
    super.key,
    required this.score,
    this.showNumber = true,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final en = context.isEnglish;
    final fg = p.forSeverity(score);
    final bg = p.bgForSeverity(score);
    final label = AppText.severityLabel(score, isEnglish: en);
    final text = showNumber
        ? '$label (${AppText.decimal(score, isEnglish: en)})'
        : label;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.3)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: fg,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
