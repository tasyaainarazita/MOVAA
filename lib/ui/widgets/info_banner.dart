import 'package:flutter/material.dart';

import '../theme/mova_colors.dart';

enum BannerKind { info, planned, warn, offline }

/// Banner jujur untuk status fitur: planned/belum dikonfigurasi/offline/dsb.
/// Dipakai agar UI tidak menyesatkan saat backend belum tersedia.
class InfoBanner extends StatelessWidget {
  const InfoBanner({
    super.key,
    required this.message,
    this.kind = BannerKind.info,
    this.title,
  });

  final String message;
  final String? title;
  final BannerKind kind;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon) = switch (kind) {
      BannerKind.info => (MovaColors.goodBg, MovaColors.charcoal, Icons.info_outline),
      BannerKind.planned => (
          MovaColors.warnBg,
          MovaColors.yellowDark,
          Icons.construction_outlined
        ),
      BannerKind.warn => (
          MovaColors.warnBg,
          MovaColors.yellowDark,
          Icons.warning_amber_rounded
        ),
      BannerKind.offline => (
          MovaColors.alertBg,
          MovaColors.alert,
          Icons.cloud_off_outlined
        ),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(title!,
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: MovaColors.charcoal,
                          fontSize: 14)),
                  const SizedBox(height: 3),
                ],
                Text(message,
                    style: const TextStyle(
                        color: MovaColors.charcoal,
                        height: 1.4,
                        fontSize: 13.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
