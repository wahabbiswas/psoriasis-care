import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../utils/app_strings.dart';
import '../../utils/constants.dart';
import '../../widgets/disclaimer_banner.dart';

class CareGuideScreen extends StatelessWidget {
  const CareGuideScreen({super.key});

  static const List<CareGuideSection> _enSections = [
    CareGuideSection(
      title: 'What is Psoriasis?',
      subtitle: 'Quick overview and core facts',
      iconKey: 'info',
      points: [
        'Psoriasis is a chronic autoimmune skin condition in which skin cells build up faster than normal.',
        'It is not contagious. Living together, sharing meals, or touching does not spread it.',
        'With consistent medical care, regular moisturizing, and trigger tracking, many people stay comfortable for long stretches.',
      ],
    ),
    CareGuideSection(
      title: 'Daily Skin Care',
      subtitle: 'Moisture retention and bathing habits',
      iconKey: 'spa',
      points: [
        'Apply a thick, fragrance-free moisturizer (e.g., petroleum jelly or ceramide cream) at least 2–3 times daily.',
        'Use lukewarm or normal-temperature water instead of very hot showers.',
        'Choose gentle moisturizing cleansers rather than harsh antiseptic or heavily scented soaps.',
        'Pat skin dry softly with a towel instead of rubbing.',
        'Avoid forcefully combing or picking scalp scales; use medicated shampoo prescribed by your doctor.',
      ],
    ),
    CareGuideSection(
      title: 'Weather & Daily Living',
      subtitle: 'Seasonal tips for dry and humid days',
      iconKey: 'wb_sunny',
      points: [
        'Dry winter air often triggers flare-ups — moisturize more frequently during colder months.',
        'In hot and humid weather, sweat can worsen itching; wear loose cotton clothes and gently dry off when sweaty.',
        'Use soft cotton bedding to minimize friction and irritation.',
        'Ask your dermatologist about suitable sunscreen or sun protection when going outdoors.',
      ],
    ),
    CareGuideSection(
      title: 'Diet & Stress Management',
      subtitle: 'Everyday habits that support calmer skin',
      iconKey: 'self_improvement',
      points: [
        'Log suspected foods in the Trigger Diary — triggers vary widely from person to person.',
        'Include fresh vegetables, seasonal fruits, omega-3-rich fish, and plenty of water.',
        'Stress is a major trigger — make time for deep breathing, walking, prayer, or quiet rest.',
        'Avoid smoking and alcohol, as they can worsen flares and reduce treatment response.',
      ],
    ),
    CareGuideSection(
      title: 'Myths vs Facts',
      subtitle: 'Stay informed, stay safe',
      iconKey: 'fact_check',
      points: [
        'Myth: Psoriasis is contagious. Fact: It never spreads from person to person.',
        'Myth: It is caused by poor hygiene. Fact: It is driven by immune system activity.',
        'Myth: Unknown steroid creams cure it permanently. Fact: Unsupervised steroids can damage skin and cause severe rebounds.',
        'Myth: You can stop medication abruptly once clear. Fact: Always adjust treatment with your doctor.',
      ],
    ),
    CareGuideSection(
      title: 'When to See a Doctor Promptly',
      subtitle: 'Warning signs not to ignore',
      iconKey: 'warning',
      isWarning: true,
      points: [
        'Sudden widespread redness, pustules, fever, or chills.',
        'Pus, spreading warmth, swelling, or severe pain in plaques (signs of infection).',
        'Joint pain, swelling, or morning stiffness in hands or feet (possible psoriatic arthritis).',
        'Eye redness, pain, or blurred vision.',
        'No improvement on current treatment or worsening low mood/anxiety.',
      ],
    ),
  ];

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
    final p = context.palette;
    final sections =
        context.isEnglish ? _enSections : AppConstants.careGuideSections;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('সোরিয়াসিস যত্ন নির্দেশিকা', 'Psoriasis Care Guide')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [p.heroStart, p.heroEnd],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr(
                    'সচেতন পরিচর্যায় সুস্থ থাকুন',
                    'Stay comfortable with daily care',
                  ),
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  context.tr(
                    'বাংলাদেশের আবহাওয়া ও দৈনন্দিন জীবনযাপনের উপযোগী অফলাইন নির্দেশিকা।',
                    'Practical offline care guidance tailored for everyday routines and changing weather.',
                  ),
                  style: TextStyle(
                    fontSize: 13.5,
                    color: p.heroSubtext,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ...sections.asMap().entries.map((entry) {
            final idx = entry.key;
            final section = entry.value;
            final accent = section.isWarning ? p.danger : p.primary;
            final bg = section.isWarning ? p.severityHighBg : p.primaryLight;

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: section.isWarning
                        ? p.danger.withValues(alpha: 0.35)
                        : p.border,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Theme(
                  data: Theme.of(context)
                      .copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    initiallyExpanded: idx == 0 || section.isWarning,
                    iconColor: p.textSecondary,
                    collapsedIconColor: p.textMuted,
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
                        color: section.isWarning ? p.danger : p.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      section.subtitle,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: p.textSecondary,
                      ),
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: section.points
                        .map(
                          (pt) => Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  margin: const EdgeInsets.only(top: 7),
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: accent,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    pt,
                                    style: TextStyle(
                                      fontSize: 14,
                                      height: 1.5,
                                      color: p.textPrimary,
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
          const SizedBox(height: 8),
          const DisclaimerBanner(),
        ],
      ),
    );
  }
}
