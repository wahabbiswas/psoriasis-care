import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/app_strings.dart';

class MetricSlider extends StatelessWidget {
  final String label;
  final String? helperText;
  final IconData icon;
  final int value;
  final ValueChanged<int> onChanged;
  final bool invertColor;

  const MetricSlider({
    super.key,
    required this.label,
    this.helperText,
    required this.icon,
    required this.value,
    required this.onChanged,
    this.invertColor = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isEn = context.isEnglish;
    final effectiveScore =
        invertColor ? (10 - value).toDouble() : value.toDouble();
    final activeColor = p.forSeverity(effectiveScore);
    final valueText = AppText.digits(value, isEnglish: isEn);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: activeColor),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                    if (helperText != null)
                      Text(
                        helperText!,
                        style: TextStyle(
                          fontSize: 12,
                          color: p.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: p.bgForSeverity(effectiveScore),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isEn ? '$valueText / 10' : '$valueText / ১০',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: activeColor,
                  ),
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: activeColor,
              inactiveTrackColor: activeColor.withValues(alpha: 0.22),
              thumbColor: activeColor,
              overlayColor: activeColor.withValues(alpha: 0.14),
              trackHeight: 5,
            ),
            child: Slider(
              value: value.toDouble(),
              min: 0,
              max: 10,
              divisions: 10,
              label: valueText,
              onChanged: (v) => onChanged(v.round()),
            ),
          ),
        ],
      ),
    );
  }
}
