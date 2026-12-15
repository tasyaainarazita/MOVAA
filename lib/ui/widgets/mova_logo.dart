import 'package:flutter/material.dart';

import '../theme/mova_colors.dart';

/// Wordmark "MOVA" dengan lencana bulat lembut — identitas final dari UI Naomi.
class MovaLogo extends StatelessWidget {
  const MovaLogo({super.key, this.fontSize = 20});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: fontSize * 1.3,
          height: fontSize * 1.3,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: <Color>[MovaColors.ringSoft, MovaColors.lavender],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.spa_rounded,
            size: fontSize * 0.75,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'MOVA',
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
            color: MovaColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
