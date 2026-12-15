import 'package:flutter/material.dart';

import '../theme/mova_colors.dart';
import '../theme/mova_theme.dart';

/// Kartu dasar MOVA (UI Naomi): sudut membulat, border halus, bayangan tipis.
class MovaCard extends StatelessWidget {
  const MovaCard({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(MovaSizes.cardPadding),
    this.color = MovaColors.surface,
    this.onTap,
    this.borderColor = MovaColors.border,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final VoidCallback? onTap;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(MovaSizes.cardRadius);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: radius,
        border: Border.all(color: borderColor),
        boxShadow: MovaTheme.softShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Tombol bulat lembut untuk ikon di header.
class MovaIconButton extends StatelessWidget {
  const MovaIconButton({
    required this.icon,
    required this.onPressed,
    super.key,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip ?? '',
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(MovaSizes.pillRadius),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: MovaColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: MovaColors.border),
          ),
          child: Icon(icon, size: 20, color: MovaColors.textHeading),
        ),
      ),
    );
  }
}

/// Pill status kecil: titik warna + teks.
class MovaStatusPill extends StatelessWidget {
  const MovaStatusPill({
    required this.label,
    required this.color,
    super.key,
    this.background,
  });

  final String label;
  final Color color;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: background ?? color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(MovaSizes.pillRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: MovaColors.textHeading,
            ),
          ),
        ],
      ),
    );
  }
}
