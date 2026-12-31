import 'package:flutter/material.dart';

import '../screens/disclaimer_screen.dart';
import '../theme/app_theme.dart';
import '../utils/app_strings.dart';

class DisclaimerBanner extends StatelessWidget {
  final String? text;

  const DisclaimerBanner({
    super.key,
    this.text,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final resolvedText =
        text ?? AppText.generalDisclaimer(isEnglish: context.isEnglish);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const DisclaimerScreen(isGate: false),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
        decoration: BoxDecoration(
          color: p.accentLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.accent.withValues(alpha: 0.3)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(Icons.info_outline, size: 18, color: p.accent),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                resolvedText,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w400,
                  color: p.accentText,
                  height: 1.5,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(Icons.chevron_right, size: 18, color: p.accent),
            ),
          ],
        ),
      ),
    );
  }
}
