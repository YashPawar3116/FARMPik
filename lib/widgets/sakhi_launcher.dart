import 'package:flutter/material.dart';
import '../screens/service_workspace.dart';
import '../utils/language.dart';

/// The same sari-clad companion as the animated service assistant. No extra tab.
class SakhiLauncher extends StatefulWidget {
  const SakhiLauncher({super.key});
  @override
  State<SakhiLauncher> createState() => _SakhiLauncherState();
}

class _SakhiLauncherState extends State<SakhiLauncher> with SingleTickerProviderStateMixin {
  late final AnimationController _animation;
  @override
  void initState() {
    super.initState();
    farmMarathi.addListener(_languageChanged);
    _animation = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900))..repeat(reverse: true);
  }
  void _languageChanged() { if (mounted) setState(() {}); }
  @override
  void dispose() { farmMarathi.removeListener(_languageChanged); _animation.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
    valueListenable: farmRoute,
    builder: (context, route, _) {
      if (route == 'workspace' || route == 'intro') return const SizedBox.shrink();
      return Align(
        alignment: Alignment.bottomRight,
        child: Padding(
          padding: EdgeInsets.only(right: 13, bottom: MediaQuery.paddingOf(context).bottom + 91),
          child: Material(
            color: Colors.transparent,
            child: Semantics(
             label: tr('Talk to Sakhi','सखीशी बोला'),
             button: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(38),
                onTap: () {
                  final c = farmNavigator.currentContext;
                  if (c != null) farmNavigator.currentState?.push<void>(MaterialPageRoute<void>(
                    settings: const RouteSettings(name: 'workspace'),
                    builder: (_) => const ServiceWorkspace(module: 'assistant'),
                  ));
                },
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  AnimatedBuilder(animation: _animation, builder: (_, child) => Transform.translate(
                    offset: Offset(0, -3 * _animation.value), child: child,
                  ), child: Container(
                    width: 66, height: 66,
                    decoration: BoxDecoration(color: const Color(0xFFE7F1DE), shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFF075A43), width: 2),
                      boxShadow: const [BoxShadow(color: Color(0x30073D31), blurRadius: 10, offset: Offset(0, 4))]),
                    child: ClipOval(child: CustomPaint(painter: _SakhiPortrait())),
                  )),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 3),
                    decoration: BoxDecoration(color: const Color(0xFF075A43), borderRadius: BorderRadius.circular(15)),
                    child: Text(tr('Sakhi','सखी'), style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _SakhiPortrait extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save(); canvas.scale(size.width / 100, size.height / 100);
    final p = Paint();
    void oval(double l,double t,double w,double h,Color c) {
      p.color=c; canvas.drawOval(Rect.fromLTWH(l,t,w,h),p);
    }
    oval(34,5,32,29,const Color(0xFF322923));
    oval(25,13,50,55,const Color(0xFF322923));
    oval(26,37,10,17,const Color(0xFFC38960));
    oval(64,37,10,17,const Color(0xFFC38960));
    oval(42,50,16,26,const Color(0xFFB77A50));
    oval(31,22,38,44,const Color(0xFFD89A6A));
    oval(31,19,38,15,const Color(0xFF322923));
    oval(45,34,5,5,const Color(0xFFA93437));
    oval(37,40,9,6,Colors.white); oval(55,40,9,6,Colors.white);
    oval(41,40,4,6,const Color(0xFF342821)); oval(56,40,4,6,const Color(0xFF342821));
    oval(47,48,5,6,const Color(0xFFC38960));
    oval(43,57,15,5,const Color(0xFF8E3C38));
    oval(12,67,76,56,const Color(0xFF267451));
    p.color=const Color(0xFFB8782D);
    canvas.drawPath(Path()..moveTo(67,68)..lineTo(81,76)..lineTo(50,110)..lineTo(34,105)..close(),p);
    p.color=const Color(0xFFF4D185); p.strokeWidth=3;
    canvas.drawLine(const Offset(67,68),const Offset(34,105),p);
    oval(27,50,5,6,const Color(0xFFE3B758)); oval(68,50,5,6,const Color(0xFFE3B758));
    canvas.restore();
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
