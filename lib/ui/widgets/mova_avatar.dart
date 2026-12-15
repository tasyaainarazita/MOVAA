import 'package:flutter/material.dart';

import '../theme/mova_colors.dart';

/// Avatar pengguna: ikon bawaan (dipilih dari set) + inisial. Tanpa unggah foto
/// agar privasi terjaga.
class MovaAvatar extends StatelessWidget {
  const MovaAvatar({
    super.key,
    required this.avatarId,
    this.initials,
    this.size = 56,
  });

  final int avatarId;
  final String? initials;
  final double size;

  static const _bgs = [
    MovaColors.olive,
    MovaColors.yellow,
    MovaColors.good,
    MovaColors.info,
    MovaColors.oliveDark,
  ];

  static const _icons = [
    Icons.spa_outlined,
    Icons.self_improvement,
    Icons.eco_outlined,
    Icons.wb_sunny_outlined,
    Icons.favorite_outline,
  ];

  @override
  Widget build(BuildContext context) {
    final i = avatarId % _bgs.length;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _bgs[i].withValues(alpha: 0.28),
        shape: BoxShape.circle,
        border: Border.all(color: MovaColors.divider),
      ),
      alignment: Alignment.center,
      child: initials != null && initials!.isNotEmpty
          ? Text(initials!,
              style: TextStyle(
                  fontSize: size * 0.36,
                  fontWeight: FontWeight.w700,
                  color: MovaColors.charcoal))
          : Icon(_icons[i], size: size * 0.48, color: MovaColors.charcoal),
    );
  }
}
