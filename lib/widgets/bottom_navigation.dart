import 'package:flutter/material.dart';
import '../utils/language.dart';

const _navForest = Color(0xFF075A43);
const _navMuted = Color(0xFF3B7453);

class FarmBottomNavigation extends StatelessWidget {
  const FarmBottomNavigation({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  static const _items = [
    (
      label: 'Home',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
    ),
    (
      label: 'Markets',
      icon: Icons.storefront_outlined,
      selectedIcon: Icons.storefront_rounded,
    ),
    (
      label: 'Supply Chain',
      icon: Icons.inventory_2_outlined,
      selectedIcon: Icons.inventory_2_rounded,
    ),
    (
      label: 'More',
      icon: Icons.more_vert_rounded,
      selectedIcon: Icons.more_vert_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) => Container(
    height: 74,
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 7),
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
    decoration: BoxDecoration(
      color: const Color(0xFFE7F1DE),
      borderRadius: BorderRadius.circular(36),
      border: Border.all(color: const Color(0xFFC9DDBF)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x120E3C2D),
          blurRadius: 16,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: LayoutBuilder(
      builder: (context, constraints) => SizedBox(
        height: 62,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (var index = 0; index < _items.length; index++)
              SizedBox(
                width: constraints.maxWidth / _items.length,
                child: _destination(index),
              ),
          ],
        ),
      ),
    ),
  );

  Widget _destination(int index) {
    final item = _items[index];
    final selected = index == selectedIndex;
    return InkWell(
      key: ValueKey(
        'navigation-${item.label.toLowerCase().replaceAll(' ', '-')}',
      ),
      onTap: () => onDestinationSelected(index),
      borderRadius: BorderRadius.circular(24),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 62,
        decoration: BoxDecoration(
          color: selected ? _navForest : Colors.transparent,
          borderRadius: BorderRadius.circular(23),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selected ? item.selectedIcon : item.icon,
              color: selected ? Colors.white : _navMuted,
              size: 24,
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                tr(item.label, const ['मुख्यपृष्ठ','बाजार','पुरवठा साखळी','इतर'][index]),
                maxLines: 1,
                style: TextStyle(
                  color: selected ? Colors.white : _navMuted,
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
