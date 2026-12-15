import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/journal/session_record.dart';
import '../../../core/usage/screen_time_logic.dart';
import '../../../state/journal_controller.dart';
import '../../../state/screen_time_controller.dart';
import '../../format.dart';
import '../../naomi_models.dart';
import '../../theme/mova_colors.dart';
import '../../widgets/widgets.dart';
import '../supporting/session_detail_screen.dart';

/// Riwayat (History) — UI Naomi, data NYATA dari Journal.
class JournalScreen extends StatelessWidget {
  const JournalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalController>();
    final screenTime = context.watch<ScreenTimeController>();
    final hasSessions = !journal.isEmpty;
    final screenDays = screenTime.history(limitDays: 14);
    final hasScreenHistory = screenDays.isNotEmpty;

    // Riwayat kosong HANYA bila tidak ada sesi postur DAN tidak ada riwayat
    // waktu layar. Keduanya independen.
    if (!hasSessions && !hasScreenHistory) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: <Widget>[
              const Padding(
                padding: EdgeInsets.fromLTRB(
                    MovaSizes.screenPadding, 12, MovaSizes.screenPadding, 0),
                child: Row(children: <Widget>[MovaLogo()]),
              ),
              const Expanded(
                child: EmptyState(
                  icon: Icons.insights_rounded,
                  title: 'Belum ada riwayat',
                  message:
                      'Sesi pemantauan posturmu dan riwayat waktu layar akan '
                      'muncul di sini. Tidak ada data contoh yang ditampilkan.',
                ),
              ),
            ],
          ),
        ),
      );
    }

    final sessions = journal.sessions;
    final todayScore = _todayScore(sessions);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              MovaSizes.screenPadding, 8, MovaSizes.screenPadding, 24),
          children: <Widget>[
            Row(
              children: <Widget>[
                const MovaLogo(),
                const Spacer(),
                MovaIconButton(
                  icon: Icons.today_rounded,
                  tooltip: 'Hari ini',
                  onPressed: () {},
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text('Kebiasaanmu',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text('Progres lebih penting dari kesempurnaan.',
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 18),

            if (hasSessions) ...<Widget>[
              // Skor posisi hari ini
              MovaCard(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: <Widget>[
                    ScoreDonut(score: todayScore),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text('Skor posisi hari ini',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: MovaColors.textSecondary)),
                          const SizedBox(height: 6),
                          Text('$todayScore / 100',
                              style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  color: MovaColors.textPrimary)),
                          const SizedBox(height: 4),
                          Text(_scoreCaption(todayScore, sessions),
                              style: const TextStyle(
                                  fontSize: 12.5,
                                  color: MovaColors.textSecondary)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: MovaSizes.gap),

              // Statistik agregat
              Row(
                children: <Widget>[
                  Expanded(
                    child: MetricGridCard(
                      icon: Icons.event_available_rounded,
                      label: 'Total sesi',
                      value: '${journal.totalSessions}',
                      caption: 'keseluruhan',
                    ),
                  ),
                  const SizedBox(width: MovaSizes.gap),
                  Expanded(
                    child: MetricGridCard(
                      icon: Icons.verified_rounded,
                      label: 'Rata-rata skor',
                      value: '${journal.avgScore.round()} / 100',
                      caption: 'semua sesi',
                      accent: MovaColors.good,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: MovaSizes.gap),
              MetricGridCard(
                icon: Icons.timer_outlined,
                label: 'Total durasi aktif',
                value: fmtDurasiRingkasId(journal.totalActive),
                caption: 'akumulasi semua sesi',
                accent: MovaColors.warning,
                wide: true,
              ),
              const SizedBox(height: MovaSizes.gap),

              // Tren mingguan
              MovaCard(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text('Tren mingguan',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: MovaColors.textPrimary)),
                    const SizedBox(height: 2),
                    const Text('Skor posisi, 7 hari terakhir',
                        style: TextStyle(
                            fontSize: 12, color: MovaColors.textSecondary)),
                    const SizedBox(height: 10),
                    WeeklyTrendChart(data: _weekly(journal.weeklyScores())),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // Sesi terbaru
              Text('Sesi terbaru',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              ...sessions.map((SessionRecord s) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _SessionTile(record: s),
                  )),
            ],

            // Riwayat waktu layar harian (independen dari postur).
            if (hasScreenHistory) ...<Widget>[
              if (hasSessions) const SizedBox(height: 22),
              Text('Waktu layar harian',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 2),
              const Text(
                'Total penggunaan perangkat per hari — berbeda dari durasi '
                'pemantauan postur.',
                style:
                    TextStyle(fontSize: 12.5, color: MovaColors.textSecondary),
              ),
              const SizedBox(height: 10),
              ...screenDays.map((DailyScreenTime d) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ScreenTimeTile(day: d),
                  )),
            ],
          ],
        ),
      ),
    );
  }

  int _todayScore(List<SessionRecord> sessions) {
    final now = DateTime.now();
    final today = sessions.where((s) =>
        s.startedAt.year == now.year &&
        s.startedAt.month == now.month &&
        s.startedAt.day == now.day);
    if (today.isEmpty) return 0;
    final avg = today.map((s) => s.positionScore).reduce((a, b) => a + b) /
        today.length;
    return avg.round();
  }

  String _scoreCaption(int score, List<SessionRecord> sessions) {
    final now = DateTime.now();
    final hasToday = sessions.any((s) =>
        s.startedAt.year == now.year &&
        s.startedAt.month == now.month &&
        s.startedAt.day == now.day);
    if (!hasToday) return 'Belum ada sesi hari ini';
    if (score >= 85) return 'Bagus sekali!';
    if (score >= 70) return 'Terus pertahankan.';
    return 'Yuk jaga posisimu.';
  }

  List<DailyScoreUi> _weekly(Map<DateTime, double> scores) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return List<DailyScoreUi>.generate(7, (int i) {
      final day = today.subtract(Duration(days: 6 - i));
      return DailyScoreUi(
        label: inisialHariId(day),
        score: (scores[day] ?? 0).round(),
        isToday: day == today,
      );
    });
  }
}

/// Tile riwayat waktu layar harian: tanggal + total durasi (data nyata).
class _ScreenTimeTile extends StatelessWidget {
  const _ScreenTimeTile({required this.day});

  final DailyScreenTime day;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isToday = day.date.year == now.year &&
        day.date.month == now.month &&
        day.date.day == now.day;

    return MovaCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: <Widget>[
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
                color: MovaColors.surfaceAlt, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: const Icon(Icons.schedule_rounded,
                size: 20, color: MovaColors.ringStrong),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  isToday ? 'Hari ini' : fmtTanggalLengkapId(day.date),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                const Text('Total waktu layar',
                    style: TextStyle(
                        fontSize: 12, color: MovaColors.textSecondary)),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(fmtJamMenitId(day.total),
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: MovaColors.textPrimary)),
        ],
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({required this.record});

  final SessionRecord record;

  @override
  Widget build(BuildContext context) {
    final bool morning = record.startedAt.hour < 12;
    final Color accent =
        morning ? MovaColors.warning : MovaColors.lavenderDeep;
    final Color accentSurface =
        morning ? MovaColors.warningSurface : MovaColors.surfaceAlt;

    return MovaCard(
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => SessionDetailScreen(record: record),
      )),
      child: Row(
        children: <Widget>[
          Container(
            width: 42,
            height: 42,
            decoration:
                BoxDecoration(color: accentSurface, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Icon(
                morning ? Icons.wb_sunny_rounded : Icons.nightlight_round,
                size: 20,
                color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  fmtTanggalJamId(record.startedAt),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  '${fmtDurasiId(record.activeDuration)} · '
                  '${record.correctionCount} koreksi · '
                  '${record.orientation.isLandscape ? 'Lanskap' : 'Potret'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12, color: MovaColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text('${record.positionScore.round()}',
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: MovaColors.textPrimary)),
          const Icon(Icons.chevron_right_rounded,
              color: MovaColors.textSecondary),
        ],
      ),
    );
  }
}
