import 'package:flutter/material.dart';

import '../theme/mova_colors.dart';

/// Judul seksi dengan aksi opsional di kanan.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(color: MovaColors.charcoal)),
          if (action != null)
            GestureDetector(
              onTap: onAction,
              child: Text(action!,
                  style: const TextStyle(
                      color: MovaColors.oliveDark,
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5)),
            ),
        ],
      ),
    );
  }
}
