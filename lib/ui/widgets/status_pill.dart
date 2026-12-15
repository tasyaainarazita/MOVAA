import 'package:flutter/material.dart';

import '../theme/mova_colors.dart';

/// Indikator status (ikon + label). Status TIDAK pernah dibedakan hanya dari
/// warna — selalu disertai ikon dan teks (aksesibilitas).
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.icon,
    this.color = MovaColors.charcoal,
    this.background,
    this.dense = false,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color? background;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: dense ? 10 : 14, vertical: dense ? 6 : 8),
      decoration: BoxDecoration(
        color: background ?? color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: dense ? 15 : 17, color: color),
          const SizedBox(width: 6),
          Text(label,
              style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontSize: dense ? 12.5 : 13.5)),
        ],
      ),
    );
  }
}
