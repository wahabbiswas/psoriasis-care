import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../utils/constants.dart';
import '../../widgets/disclaimer_banner.dart';

class CareGuideScreen extends StatelessWidget {
  const CareGuideScreen({super.key});

  IconData _iconForKey(String key) {
    switch (key) {
      case 'spa':
        return Icons.spa_outlined;
      case 'wb_sunny':
        return Icons.wb_sunny_outlined;
      case 'self_improvement':
        return Icons.self_improvement_outlined;
      case 'fact_check':
        return Icons.fact_check_outlined;
      case 'warning':
        return Icons.warning_amber_rounded;
      default:
        return Icons.info_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('সোরিয়াসিস যত্ন নির্দেশিকা')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primary, AppColors.primaryDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'সচেতন পরিচর্যায় সুস্থ থাকুন',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'বাংলাদেশের আবহাওয়া ও দৈনন্দিন জীবনযাপনের উপযোগী অফলাইন নির্দেশিকা।',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFFD9F0EE),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 14),
          ...AppConstants.careGuideSections.asMap().entries.map((entry) {
            final idx = entry.key;
            final section = entry.value;
            final accent =
                section.isWarning ? AppColors.danger : AppColors.primary;
            final bg = section.isWarning
                ? AppColors.severityHighBg
                : AppColors.primaryLight;

            return Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: section.isWarning
                        ? AppColors.danger.withValues(alpha: 0.35)
                        : AppColors.border,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Theme(
                  data: Theme.of(context)
                      .copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    initiallyExpanded: idx == 0 || section.isWarning,
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _iconForKey(section.iconKey),
                        color: accent,
                        size: 22,
                      ),
                    ),
                    title: Text(
                      section.title,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: section.isWarning
                            ? AppColors.danger
                            : AppColors.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      section.subtitle,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    childrenPadding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: section.points
                        .map(
                          (pt) => Padding(
                            padding: EdgeInsets.only(top: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  margin: EdgeInsets.only(top: 7),
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: accent,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    pt,
                                    style: TextStyle(
                                      fontSize: 14,
                                      height: 1.5,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
            );
          }),
          SizedBox(height: 8),
          const DisclaimerBanner(),
        ],
      ),
    );
  }
}
