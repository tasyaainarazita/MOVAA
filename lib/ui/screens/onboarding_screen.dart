import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/local/local_store.dart';
import '../routes.dart';
import '../theme/mova_colors.dart';
import '../widgets/widgets.dart';

typedef _Slide = ({String title, String subtitle, String body, int variant});

/// Onboarding — UI Naomi (ilustrasi CustomPainter), Bahasa Indonesia.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;

  static const List<_Slide> _slides = <_Slide>[
    (
      title: 'Pahami kebiasaan perangkatmu',
      subtitle: 'Scroll lebih cerdas. Terasa lebih baik.',
      body:
          'MOVA membaca orientasi HP lewat accelerometer & gyroscope sebagai '
          'sinyal cara kamu memegang perangkat — bukan pengukuran medis.',
      variant: 0,
    ),
    (
      title: 'Kalibrasi sesuai kenyamananmu',
      subtitle: 'Tak ada sudut sempurna yang kaku.',
      body:
          'Kamu menetapkan posisi acuan nyamanmu sendiri, dan MOVA '
          'membandingkan terhadap acuan itu.',
      variant: 2,
    ),
    (
      title: 'Dorongan lembut, bukan rewel',
      subtitle: 'Diam atau berjalan.',
      body:
          'Pengingat halus hanya muncul setelah kamu bergeser cukup lama, plus '
          'pengingat istirahat — jadi gerakan sesaat tak memicu alarm palsu.',
      variant: 1,
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await context.read<LocalStore>().setOnboardingSeen(true);
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(Routes.login);
  }

  void _next() {
    if (_page < _slides.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    _finish();
  }

  @override
  Widget build(BuildContext context) {
    final bool isLast = _page == _slides.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: MovaSizes.screenPadding),
          child: Column(
            children: <Widget>[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  const MovaLogo(fontSize: 22),
                  TextButton(onPressed: _finish, child: const Text('Lewati')),
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _slides.length,
                  onPageChanged: (int index) => setState(() => _page = index),
                  itemBuilder: (BuildContext context, int index) {
                    final _Slide slide = _slides[index];
                    return SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const SizedBox(height: 10),
                          Text(slide.title,
                              style:
                                  Theme.of(context).textTheme.displaySmall),
                          const SizedBox(height: 6),
                          Text(slide.subtitle,
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: MovaColors.ringStrong)),
                          const SizedBox(height: 10),
                          Text(slide.body,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyLarge
                                  ?.copyWith(
                                      color: MovaColors.textSecondary)),
                          const SizedBox(height: 22),
                          OnboardingIllustration(variant: slide.variant),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List<Widget>.generate(_slides.length, (int index) {
                  final bool active = index == _page;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color:
                          active ? MovaColors.ringStrong : MovaColors.ringSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _next,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(isLast ? 'Mulai' : 'Lanjut'),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward_rounded, size: 18),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text('Scroll lebih cerdas. Terasa lebih baik.',
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
