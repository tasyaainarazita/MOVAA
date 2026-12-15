import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/achievements/achievement.dart';
import '../../../state/journal_controller.dart';
import '../../theme/mova_colors.dart';

/// Achievements — badge dari data sesi NYATA (bukan dummy permanen).
class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalController>();
    final items = AchievementEngine.evaluate(journal.sessions);
    final unlocked = items.where((a) => a.unlocked).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Pencapaian')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Text('$unlocked dari ${items.length} terbuka',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text(
              'Lencana diperoleh dari sesi nyatamu dan diperbarui seiring '
              'waktu.',
              style: TextStyle(color: MovaColors.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 18),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.92,
              children: items.map(_AchievementCard.new).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _AchievementCard extends StatelessWidget {
  const _AchievementCard(this.a);
  final Achievement a;

  @override
  Widget build(BuildContext context) {
    final locked = !a.unlocked;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: locked ? MovaColors.surfaceAlt.withValues(alpha: 0.4)
            : MovaColors.goodBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: locked ? MovaColors.divider : MovaColors.good.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: locked ? MovaColors.surface : MovaColors.white,
              shape: BoxShape.circle,
            ),
            child: Icon(a.icon,
                color: locked ? MovaColors.textFaint : MovaColors.good,
                size: 26),
          ),
          const Spacer(),
          Text(a.title,
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14.5,
                  color: locked ? MovaColors.textMuted : MovaColors.charcoal)),
          const SizedBox(height: 3),
          Text(a.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 12, color: MovaColors.textMuted, height: 1.3)),
          const SizedBox(height: 10),
          if (locked)
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: a.progress,
                minHeight: 6,
                backgroundColor: MovaColors.surface,
                valueColor:
                    const AlwaysStoppedAnimation(MovaColors.oliveDark),
              ),
            )
          else
            Row(
              children: const [
                Icon(Icons.check_circle, size: 15, color: MovaColors.good),
                SizedBox(width: 4),
                Text('Terbuka',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: MovaColors.good)),
              ],
            ),
        ],
      ),
    );
  }
}
