import 'package:flutter/material.dart';

import '../theme/mova_colors.dart';
import 'mova_card.dart';

/// Kartu metrik (UI Naomi): lencana ikon + label + nilai + caption opsional.
class MetricGridCard extends StatelessWidget {
  const MetricGridCard({
    required this.icon,
    required this.label,
    required this.value,
    super.key,
    this.caption,
    this.accent = MovaColors.ringStrong,
    this.wide = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? caption;
  final Color accent;

  /// true untuk kartu yang memanjang satu baris penuh.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final Widget texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: MovaColors.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: MovaColors.textPrimary,
          ),
        ),
        if (caption != null) ...<Widget>[
          const SizedBox(height: 2),
          Text(
            caption!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              color: MovaColors.textSecondary,
            ),
          ),
        ],
      ],
    );

    final Widget badge = Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 20, color: accent),
    );

    return MovaCard(
      padding: const EdgeInsets.all(14),
      child: wide
          ? Row(
              children: <Widget>[
                badge,
                const SizedBox(width: 12),
                Expanded(child: texts),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[badge, const SizedBox(height: 12), texts],
            ),
    );
  }
}
