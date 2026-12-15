import 'package:flutter/material.dart';

import '../naomi_models.dart';
import '../theme/mova_colors.dart';

/// Bar chart 7 hari (UI Naomi): batang membulat pastel biru-ungu, hari ini
/// disorot dengan badge skor di atasnya.
class WeeklyTrendChart extends StatelessWidget {
  const WeeklyTrendChart({required this.data, super.key, this.height = 150});

  final List<DailyScoreUi> data;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return SizedBox(height: height);
    }
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          const double badgeHeight = 22;
          const double labelHeight = 20;
          final double barArea =
              constraints.maxHeight - badgeHeight - labelHeight - 8;

          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: data.map((DailyScoreUi day) {
              final double ratio = (day.score / 100).clamp(0.0, 1.0);
              final double barHeight = (barArea * ratio).clamp(6.0, barArea);
              return Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: <Widget>[
                    SizedBox(
                      height: badgeHeight,
                      child: day.isToday && day.score > 0
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: MovaColors.textPrimary,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${day.score}',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: Container(
                        height: barHeight,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: day.isToday
                                ? const <Color>[
                                    MovaColors.ringStrong,
                                    MovaColors.lavenderDeep,
                                  ]
                                : <Color>[
                                    MovaColors.ringSoft,
                                    MovaColors.lavender.withValues(alpha: 0.8),
                                  ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    SizedBox(
                      height: labelHeight,
                      child: Center(
                        child: Text(
                          day.label,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: day.isToday
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: day.isToday
                                ? MovaColors.textPrimary
                                : MovaColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(growable: false),
          );
        },
      ),
    );
  }
}
