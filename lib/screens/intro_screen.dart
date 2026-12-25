import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'home_screen.dart';
import '../utils/language.dart';

const _forest = Color(0xFF073B34);
const _deepForest = Color(0xFF06463D);
const _cream = Color(0xFFFFF9E9);
const _backgroundAsset = 'assets/images/farmpik_intro_background.png';

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with TickerProviderStateMixin {
  late final AnimationController _revealController;
  late final AnimationController _backgroundBlurController;
  late final AnimationController _waterController;
  late final Animation<double> _contentOpacity;
  late final Animation<Offset> _contentOffset;

  @override
  void initState() {
    super.initState();
    _revealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _backgroundBlurController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _contentOpacity = CurvedAnimation(
      parent: _revealController,
      curve: const Interval(0.12, 0.78, curve: Curves.easeOut),
    );
    _contentOffset =
        Tween<Offset>(begin: const Offset(0, .045), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _revealController,
            curve: const Interval(0.04, 0.92, curve: Curves.easeOutCubic),
          ),
        );
    _waterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();

    unawaited(_revealIntro());
  }

  @override
  void dispose() {
    _revealController.dispose();
    _backgroundBlurController.dispose();
    _waterController.dispose();
    super.dispose();
  }

  Future<void> _revealIntro() async {
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    await _backgroundBlurController.forward();
    if (!mounted) return;
    await _revealController.forward();
  }

  void _openDashboard() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const HomeScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 420),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          _backgroundImage(),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-.72, -.02),
                    radius: .78,
                    colors: [
                      const Color(0x80521A80),
                      const Color(0x3B521A80),
                      const Color(0x00521A80),
                    ],
                    stops: const [0, .48, 1],
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -.08),
                    radius: 1.35,
                    colors: [
                      const Color(0x38030E0C),
                      const Color(0x26030E0C),
                      const Color(0x00030E0C),
                    ],
                    stops: const [0, .56, 1],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: FadeTransition(
              opacity: _contentOpacity,
              child: SlideTransition(
                position: _contentOffset,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _topBar(),
                      const SizedBox(height: 35),
                      AnimatedBuilder(
                        animation: _revealController,
                        child: _IntroCopy(key: ValueKey(farmMarathi.value)),
                        builder: (context, child) => ClipPath(
                          clipper: _WaterFlowTextClipper(
                            progress: Curves.easeInOutCubic.transform(
                              (_revealController.value / .84).clamp(0.0, 1.0),
                            ),
                          ),
                          child: child,
                        ),
                      ),
                      const Spacer(),
                      Padding(
                        padding: EdgeInsets.only(bottom: 20 + bottomInset),
                        child: Padding(
                          padding: const EdgeInsets.only(right: 14),
                          child: _GetStartedButton(
                            animation: _waterController,
                            onPressed: _openDashboard,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _backgroundImage() => AnimatedBuilder(
    animation: _backgroundBlurController,
    child: Image.asset(
      _backgroundAsset,
      fit: BoxFit.cover,
      alignment: Alignment.center,
      errorBuilder: (context, error, stackTrace) =>
          const _IntroBackgroundFallback(),
    ),
    builder: (context, child) {
      final sigma = _backgroundBlurController.value * 3;
      if (sigma == 0) return child!;
      return ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: child,
      );
    },
  );

  Widget _topBar() => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Expanded(child: _BrandLockup(key: ValueKey(farmMarathi.value))),
      TextButton(
        onPressed: () => setState(() => farmMarathi.value = !farmMarathi.value),
        style: TextButton.styleFrom(backgroundColor: _cream, foregroundColor: _forest),
        child: Text(tr('मराठी','English')),
      ),
    ],
  );
}

class _BrandLockup extends StatelessWidget {
  const _BrandLockup({super.key});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: const Color(0xFFFFF5D8).withValues(alpha: .76),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: Colors.white.withValues(alpha: .72)),
        ),
        child: const Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              right: 8,
              top: 7,
              child: CircleAvatar(
                radius: 11,
                backgroundColor: Color(0xFFE3AD27),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(top: 7, right: 4),
              child: Icon(Icons.eco_rounded, color: _forest, size: 39),
            ),
          ],
        ),
      ),
      const SizedBox(width: 10),
      Flexible(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'FARMPik',
              maxLines: 1,
              style: TextStyle(
                color: _forest,
                fontSize: 28,
                height: 1,
                fontWeight: FontWeight.w900,
                letterSpacing: -.8,
              ),
            ),
            const SizedBox(height: 5),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                tr('YOUR FIELD · YOUR FUTURE','आपली शेती · आपले भविष्य'),
                style: TextStyle(
                  color: _forest,
                  fontSize: 8.5,
                  letterSpacing: .5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _IntroCopy extends StatelessWidget {
  const _IntroCopy({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in farmMarathi.value ? ['आपल्या श्रमांना', 'मिळू दे'] : ['From your field,', 'to a brighter'])
            Text(
              line,
              style: TextStyle(
                color: Colors.white,
                fontFamily: 'serif',
                fontSize: 36,
                height: 1,
                letterSpacing: -.7,
                fontWeight: FontWeight.w700,
                shadows: [
                  Shadow(
                    color: Color.fromRGBO(4, 29, 26, .52),
                    blurRadius: 11,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
            ),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                tr('TOMORROW','उज्वल भविष्य'),
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  color: Color(0xFFFFE8A4),
                  fontFamily: 'Lobster',
                  fontSize: 48,
                  height: 1.15,
                  letterSpacing: .25,
                  fontWeight: FontWeight.w400,
                  shadows: [
                    Shadow(
                      color: Color.fromRGBO(28, 9, 63, .52),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      Text(tr('Know the weather. Find the right market.\nDiscover schemes. Talk to Sakhi.','हवामान जाणून घ्या. योग्य बाजार शोधा.\nयोजना तपासा. सखीशी बोला.'),
        style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.5, fontWeight: FontWeight.w600,
          shadows: [Shadow(color: Colors.black54, blurRadius: 8)])),
    ],
  );
}

class _GetStartedButton extends StatelessWidget {
  const _GetStartedButton({required this.animation, required this.onPressed});

  final Animation<double> animation;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 76,
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(40),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(40),
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, child) => Ink(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_deepForest, Color(0xFF075A4C)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(40),
              border: Border.all(
                color: const Color(0xFFFFE8A4).withValues(alpha: .78),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: _deepForest.withValues(alpha: .28),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(40),
              child: CustomPaint(
                painter: _WaterFlowPainter(progress: animation.value),
                child: child,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    tr('Get Started','सुरू करा'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: 'sans-serif',
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: .2,
                    ),
                  ),
                ),
                CircleAvatar(
                  radius: 27,
                  backgroundColor: _cream,
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    color: _forest,
                    size: 29,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _WaterFlowTextClipper extends CustomClipper<Path> {
  const _WaterFlowTextClipper({required this.progress});

  final double progress;

  @override
  Path getClip(Size size) {
    final p = progress.clamp(0.0, 1.0);
    final amplitude = 28 * math.sin(math.pi * p);
    final phase = p * math.pi * 4;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0);

    for (var x = size.width; x >= 0; x -= 2) {
      final wave = math.sin((x / size.width * math.pi * 2) + phase);
      final y = (size.height * p + wave * amplitude).clamp(0.0, size.height);
      path.lineTo(x, y);
    }

    return path..close();
  }

  @override
  bool shouldReclip(covariant _WaterFlowTextClipper oldClipper) =>
      oldClipper.progress != progress;
}

class _WaterFlowPainter extends CustomPainter {
  const _WaterFlowPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final phase = progress * math.pi * 2;
    for (var layer = 0; layer < 2; layer++) {
      final path = Path()..moveTo(0, size.height * (.70 + layer * .09));
      for (var x = 0.0; x <= size.width; x += 8) {
        final wave = math.sin((x / size.width * math.pi * 2) + phase + layer);
        final y = size.height * (.70 + layer * .09) + wave * 4;
        path.lineTo(x, y);
      }
      path
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF72D6A0)
              .withValues(alpha: layer == 0 ? .16 : .11)
          ..style = PaintingStyle.fill,
      );
    }

    final shimmerX = (progress * 1.35 - .15) * size.width;
    final shimmer = Paint()
      ..shader = ui.Gradient.linear(
        Offset(shimmerX - 35, 0),
        Offset(shimmerX + 35, size.height),
        [
          Colors.white.withValues(alpha: 0),
          Colors.white.withValues(alpha: .15),
          Colors.white.withValues(alpha: 0),
        ],
        const [0, .5, 1],
      );
    canvas.drawRect(Offset.zero & size, shimmer);
  }

  @override
  bool shouldRepaint(covariant _WaterFlowPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _IntroBackgroundFallback extends StatelessWidget {
  const _IntroBackgroundFallback();

  @override
  Widget build(BuildContext context) => const CustomPaint(
    painter: _FallbackLandscapePainter(),
    child: SizedBox.expand(),
  );
}

class _FallbackLandscapePainter extends CustomPainter {
  const _FallbackLandscapePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sky = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF4B7EC9), Color(0xFFFFC58A), Color(0xFFF2A26B)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, sky);
    canvas.drawCircle(
      Offset(size.width * .16, size.height * .47),
      size.width * .045,
      Paint()..color = const Color(0xFFFFF4D3),
    );
    _hill(canvas, size, .57, const Color(0xFF6779A7), .17, .025);
    _hill(canvas, size, .68, const Color(0xFF445D62), .12, .035);
    _hill(canvas, size, .78, const Color(0xFF384E37), .09, .02);
    final field = Paint()..color = const Color(0xFF61733D);
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * .82, size.width, size.height * .18),
      field,
    );
    for (var row = 0; row < 5; row++) {
      final y = size.height * (.84 + row * .034);
      final furrow = Paint()
        ..color = const Color(0xFFFFD270).withValues(alpha: .32)
        ..strokeWidth = size.width * .012
        ..style = PaintingStyle.stroke;
      final path = Path()
        ..moveTo(-size.width * .08, y)
        ..quadraticBezierTo(
          size.width * .5,
          y - size.height * .025,
          size.width * 1.08,
          y,
        );
      canvas.drawPath(path, furrow);
    }
  }

  void _hill(
    Canvas canvas,
    Size size,
    double horizon,
    Color color,
    double amplitude,
    double phase,
  ) {
    final path = Path()..moveTo(0, size.height * horizon);
    for (var x = 0.0; x <= size.width; x += 12) {
      final y =
          size.height *
          (horizon +
              math.sin(x / size.width * math.pi * 3 + phase) * amplitude);
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _FallbackLandscapePainter oldDelegate) => false;
}
