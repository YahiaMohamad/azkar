import 'package:flutter/material.dart';

import '../services/store.dart';
import '../theme/app_theme.dart';
import '../widgets/brand.dart';
import 'reader_screen.dart';
import 'sheets.dart';

/// Four screens, shown once, asking for no permission.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onDone,
    this.initialPage = 0,
  });

  final VoidCallback onDone;
  final int initialPage;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final _pages = PageController(initialPage: widget.initialPage);
  late int _page = widget.initialPage;

  static const _copy = [
    (
      'أذكارك كل يوم في مكان هادي',
      'أذكار الصباح والمساء، وبعد الصلاة، وقبل النوم، وأدعية من القرآن والسنة. كلها شغالة من غير نت.',
    ),
    (
      'اضغط وعدّ، وسيب الحساب علينا',
      'اضغط على الكلام أو على الدايرة. ولما العدد يكمل هتتنقل للذكر اللي بعده لوحدك.',
    ),
    (
      'بيبدأ بالمناسب لوقتك',
      'الصبح هتلاقي أذكار الصباح قدامك، وبعد العصر أذكار المساء. ولو خرجت في النص هتكمّل من مكان ما وقفت.',
    ),
    (
      'اختار الخط اللي يريّح عينك',
      'وتقدر تغيّره بعدين من زرار «الخط» فوق صفحة القراية.',
    ),
  ];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _finish() {
    Store.instance.onboarded = true;
    widget.onDone();
  }

  Widget _art(int i) {
    final c = context.colors;
    switch (i) {
      case 0:
        return const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            NoonMark(size: 132),
            Wordmark(size: 34),
            SizedBox(height: 14),
            NameVerse(size: 24),
          ],
        );
      case 1:
        return CounterButton(
          size: 150,
          done: 2,
          total: 3,
          onTap: () {},
          onLongPress: () {},
        );
      case 2:
        Widget card(
          String when,
          String title,
          Color bg,
          Color fg, {
          double? bar,
        }) => Container(
          width: 270,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: c.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(when, style: TextStyle(fontSize: 13, color: fg)),
              Text(
                title,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
              if (bar != null) ...[
                const SizedBox(height: 8),
                ThinBar(bar, track: Colors.white24),
              ],
            ],
          ),
        );
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            card('وقت الصبح', 'أذكار الصباح', c.hero, c.onHero, bar: .4),
            card('بعد العصر', 'أذكار المساء', c.card, c.ink),
          ],
        );
      default:
        return const SoftCard(
          radius: 24,
          padding: EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: SizedBox(width: 290, child: FontPicker()),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final last = _page == _copy.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 52,
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: last
                    ? null
                    : Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: TextButton(
                          onPressed: _finish,
                          child: const Text('تخطّى'),
                        ),
                      ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: _copy.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) => Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _art(i),
                        const SizedBox(height: 36),
                        Text(
                          _copy[i].$1,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 24,
                            height: 1.45,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _copy[i].$2,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 17,
                            height: 1.8,
                            color: c.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _copy.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _page ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page ? c.primary : c.line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
              child: FilledButton(
                onPressed: last
                    ? _finish
                    : () => _pages.nextPage(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOut,
                      ),
                child: Text(last ? 'يلا نبدأ' : 'التالي'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
