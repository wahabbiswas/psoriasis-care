import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/bengali_format.dart';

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
    final fg = p.forSeverity(score);
    final bg = p.bgForSeverity(score);
    final text = showNumber
        ? '${BnFormat.severityLabel(score)} (${BnFormat.decimal(score)})'
        : BnFormat.severityLabel(score);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.28)),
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
