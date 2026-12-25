import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/bottom_navigation.dart';
import '../widgets/page_background.dart';
import '../widgets/soft_edge_image.dart';
import 'market_comparison_screen.dart';
import 'supply_chain_screen.dart';
import 'service_workspace.dart';
import '../utils/language.dart';

const _forest = Color(0xFF073D31);
const _green = Color(0xFF075A43);
const _cream = Color(0xFFFDFAF3);
const _ink = Color(0xFF202522);
const _muted = Color(0xFF626967);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedTab = 0;
  final String _selectedCrop = 'Onion';

  @override
  void initState() {
    super.initState();
    farmMarathi.addListener(_languageChanged);
  }
  void _languageChanged() { if (mounted) setState(() {}); }
  @override
  void dispose() {
    farmMarathi.removeListener(_languageChanged);
    super.dispose();
  }

  Future<void> _openComparison() async {
    await Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, animation, _) =>
            MarketComparisonScreen(initialCrop: _selectedCrop),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          ),
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, .04),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
      ),
    );
  }

  void _openService(String module, {String? tab}) { openWorkspace(context, module, tab: tab); }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: _cream,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
    child: PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: switch (_selectedTab) {
            0 => _homePage(),
            2 => SupplyChainScreen(key: ValueKey(farmMarathi.value)),
            _ => _otherTabPage(),
          },
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: FarmBottomNavigation(
            selectedIndex: _selectedTab,
            onDestinationSelected: (index) =>
                setState(() => _selectedTab = index),
          ),
        ),
      ),
    ),
  );

  Widget _homePage() => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(23, 10, 23, 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _headerHero(),
        const SizedBox(height: 8),
        _sectionHeading(tr('Quick Actions','जलद सेवा')),
        const SizedBox(height: 11),
        _quickActions(),
        const SizedBox(height: 23),
        _sectionHeading(tr('Farmer services','शेतकरी सेवा')),
        const SizedBox(height: 11),
        _serviceTiles(),
        const SizedBox(height: 88),
      ],
    ),
  );

  Widget _header() => SizedBox(
    height: 47,
    child: Row(
      children: [
        const SizedBox(
          width: 46,
          height: 48,
          child: Icon(Icons.spa_rounded, color: _green, size: 33),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'FARMPik',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _forest,
                  fontFamily: 'serif',
                  fontSize: 18,
                  height: 1.05,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 3),
              Text(
                tr('Farmer services','शेतकरी सेवा'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: _muted, fontSize: 11.5),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: () => farmMarathi.value = !farmMarathi.value,
          style: TextButton.styleFrom(foregroundColor: _forest, padding: const EdgeInsets.symmetric(horizontal: 4)),
          child: Text(tr('मराठी','EN')),
        ),
        IconButton(
          onPressed: () => _openService('news'),
          icon: const Icon(Icons.notifications_none_rounded),
          color: _ink,
          tooltip: tr('Agriculture news','कृषी बातम्या'),
        ),
        const SizedBox(width: 2),
        InkWell(
          onTap: () => _openService('profile'),
          borderRadius: BorderRadius.circular(22),
          child: const CircleAvatar(radius: 20, backgroundColor: Color(0xFFF8DDB7),
            child: Icon(Icons.person_outline_rounded, color: _forest)),
        ),
      ],
    ),
  );

  Widget _headerHero() => SizedBox(
    height: 320,
    child: LayoutBuilder(
      builder: (context, constraints) => Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: 4,
            right: -23,
            width: constraints.maxWidth + 3,
            height: 320,
            child: SoftEdgeImage(
              asset: 'assets/images/Dashbboard1.png',
              key: const ValueKey('dashboard-hero-image'),
              fit: BoxFit.cover,
              alignment: Alignment.centerRight,
            ),
          ),
          Positioned(top: 0, left: 0, right: 0, child: _header()),
          Positioned(
            left: 8,
            top: 73,
            width: constraints.maxWidth * .53,
            child: Text(
              tr('Better\nMarkets\nBrighter\nHarvests','योग्य बाजार\nसमृद्ध शेती'),
              style: TextStyle(
                color: _forest,
                fontFamily: 'serif',
                fontSize: 29,
                height: 1.02,
                fontWeight: FontWeight.w800,
                letterSpacing: -.5,
              ),
            ),
          ),
          Positioned(
            left: 8,
            top: 201,
            width: constraints.maxWidth * .55,
            child: Text(
              tr('Plan smarter.\nSell at the right market.\nGrow with confidence.','शेतीचे नियोजन करा.\nयोग्य बाजार निवडा.\nआत्मविश्वासाने प्रगती करा.'),
              style: TextStyle(
                color: Color(0xFF3F4946),
                fontSize: 12.5,
                height: 1.45,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _sectionHeading(String title) => Text(
    title,
    style: const TextStyle(
      color: _ink,
      fontSize: 17,
      fontWeight: FontWeight.w700,
    ),
  );

  Widget _quickActions() => Row(
    children: [
      Expanded(
        flex: 2,
        child: _quickAction(
          tr('Compare\nMarkets','बाजार तुलना'),
          Icons.bar_chart_rounded,
          const Color(0xFF176149),
          Colors.white,
          _openComparison,
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        flex: 1,
        child: _quickAction(
          tr('My\nLots','माझे लॉट'),
          Icons.inventory_2_outlined,
          const Color(0xFFE1EED5),
          _forest,
          () => _openService('lots'),
        ),
      ),
    ],
  );

  Widget _quickAction(
    String label,
    IconData icon,
    Color background,
    Color foreground,
    VoidCallback onTap,
  ) => _AnimatedQuickAction(
    label: label,
    icon: icon,
    background: background,
    foreground: foreground,
    onTap: onTap,
  );

  Widget _serviceTiles() => Column(children: [
    Row(children: [
      Expanded(child: _quickAction(tr('Weather','हवामान'), Icons.cloud_outlined, const Color(0xFFE1EED5), _forest, () => _openService('weather'))),
      const SizedBox(width: 8),
      Expanded(child: _quickAction(tr('Schemes','योजना'), Icons.assignment_outlined, const Color(0xFFF9E7BC), _forest, () => _openService('schemes'))),
      const SizedBox(width: 8),
      Expanded(child: _quickAction(tr('News','बातम्या'), Icons.newspaper_rounded, const Color(0xFFE1EED5), _forest, () => _openService('news'))),
    ]),
    const SizedBox(height: 10),
    Row(children: [
      Expanded(child: _quickAction(tr('Create lot','लॉट तयार करा'), Icons.add_box_outlined, const Color(0xFF176149), Colors.white, () => _openService('newlot'))),
      const SizedBox(width: 8),
      Expanded(child: _quickAction(tr('Find buyers','खरेदीदार शोधा'), Icons.groups_outlined, const Color(0xFFE1EED5), _forest, () => _openService('marketplace', tab: 'demands'))),
      const SizedBox(width: 8),
      Expanded(child: _quickAction(tr('Offers','ऑफर'), Icons.handshake_outlined, const Color(0xFFF9E7BC), _forest, () => _openService('offers'))),
    ]),
  ]);

  Widget _otherTabPage() => ListView(
    padding: const EdgeInsets.fromLTRB(22, 20, 22, 115),
    children: [
      _header(),
      const SizedBox(height: 22),
      _sectionHeading(_selectedTab == 1 ? tr('Market services','बाजार सेवा') : tr('More services','इतर सेवा')),
      const SizedBox(height: 12),
      if (_selectedTab == 1) ...[
        _linkCard(tr('Compare markets','बाजार तुलना'), tr('Compare mandi prices and transport costs','बाजारभाव व वाहतूक खर्च'), Icons.bar_chart_rounded, _openComparison),
        _linkCard(tr('Marketplace','बाजारपेठ'), tr('Browse active crop lots','उपलब्ध शेतमाल पहा'), Icons.storefront_outlined, () => _openService('marketplace')),
        _linkCard(tr('Price trends','बाजारभाव कल'), tr('Review recent price observations','अलीकडील बाजारभाव पहा'), Icons.show_chart_rounded, () => _openService('market')),
      ] else ...[
        _linkCard(tr('My account','माझे खाते'), tr('Sign in or edit your profile','लॉग इन किंवा प्रोफाइल बदला'), Icons.person_outline, () => _openService('profile')),
        _linkCard(tr('Buyer demands','खरेदी मागण्या'), tr('Post or browse requirements','मागणी नोंदवा किंवा पहा'), Icons.assignment_outlined, () => _openService('marketplace', tab: 'demands')),
        _linkCard(tr('My lots','माझे लॉट'), tr('Manage your produce','शेतमाल व्यवस्थापन'), Icons.inventory_2_outlined, () => _openService('lots')),
        _serviceTiles(),
      ],
    ],
  );

  Widget _linkCard(String title, String subtitle, IconData icon, VoidCallback action) => Card(
      color: const Color(0xFFF9FBF6), margin: const EdgeInsets.only(bottom: 11),
      child: ListTile(contentPadding: const EdgeInsets.all(13), leading: Icon(icon, color: _forest, size: 28),
        title: Text(title, style: const TextStyle(color: _forest,fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle, style: const TextStyle(color: _muted)),
        trailing: const Icon(Icons.chevron_right_rounded, color: _forest), onTap: action),
    );
}

class _AnimatedQuickAction extends StatefulWidget {
  const _AnimatedQuickAction({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  @override
  State<_AnimatedQuickAction> createState() => _AnimatedQuickActionState();
}

class _AnimatedQuickActionState extends State<_AnimatedQuickAction> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: widget.onTap,
    onHighlightChanged: (pressed) => setState(() => _pressed = pressed),
    borderRadius: BorderRadius.circular(20),
    child: AnimatedScale(
      scale: _pressed ? .96 : 1,
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 84,
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 11),
        decoration: BoxDecoration(
          color: widget.background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: widget.foreground == Colors.white
                ? const Color(0xFF80A774)
                : const Color(0xFF7FA76F),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0E3C2D)
                  .withValues(alpha: _pressed ? .16 : .08),
              blurRadius: _pressed ? 12 : 8,
              offset: Offset(0, _pressed ? 5 : 3),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(widget.icon, color: widget.foreground, size: 27),
            Text(
              widget.label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: widget.background == const Color(0xFF176149)
                    ? Colors.white
                    : _ink,
                fontSize: 11.5,
                height: 1.16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
