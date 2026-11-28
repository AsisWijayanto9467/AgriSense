import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';

class BottomNavBar extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const BottomNavBar({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(top: BorderSide(color: AppColors.outline)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF075E42).withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 80, // ⭐ dinaikkan dari 72 → 80
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Baris item biasa (kiri, tengah-kiri, tengah-kanan, kanan)
              Row(
                children: [
                  Expanded(
                    child: _NavItem(
                      icon: Icons.home_outlined,
                      activeIcon: Icons.home,
                      label: 'Home',
                      selected: navigationShell.currentIndex == 0,
                      onTap: () => _go(0),
                    ),
                  ),
                  Expanded(
                    child: _NavItem(
                      icon: Icons.eco_outlined,
                      activeIcon: Icons.eco,
                      label: 'My Plant',
                      selected: navigationShell.currentIndex == 1,
                      onTap: () => _go(1),
                    ),
                  ),
                  // Ruang kosong untuk Scan (diisi Positioned di bawah)
                  const Expanded(child: SizedBox()),
                  Expanded(
                    child: _NavItem(
                      icon: Icons.chat_bubble_outline,
                      activeIcon: Icons.chat_bubble,
                      label: 'Chatbot',
                      selected: navigationShell.currentIndex == 3,
                      onTap: () => _go(3),
                    ),
                  ),
                  Expanded(
                    child: _NavItem(
                      icon: Icons.person_outline,
                      activeIcon: Icons.person,
                      label: 'Profile',
                      selected: navigationShell.currentIndex == 4,
                      onTap: () => _go(4),
                    ),
                  ),
                ],
              ),

              // Scan button — di tengah, menonjol ke atas
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Transform.translate(
                    offset: const Offset(0, -22),
                    child: _ScanFab(
                      selected: navigationShell.currentIndex == 2,
                      onTap: () => _go(2),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _go(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }
}

// ============================================================
// NAV ITEM — dengan animasi scale + indikator pill
// ============================================================
class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.onSurfaceVariant;

    return InkWell(
      onTap: onTap,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icon dengan animasi scale saat aktif
            AnimatedScale(
              scale: selected ? 1.1 : 1.0,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              child: Icon(
                selected ? activeIcon : icon,
                size: 22,
                color: color,
              ),
            ),
            const SizedBox(height: 3),
            // Label
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: color,
                letterSpacing: 0.25,
              ),
              child: Text(label),
            ),
            const SizedBox(height: 3),
            // Indikator pill di bawah label saat aktif
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: selected ? 16 : 0,
              height: 3,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// SCAN FAB — tombol tengah yang menonjol
// ============================================================
class _ScanFab extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;

  const _ScanFab({required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Tombol bulat
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.surface, width: 4),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF075E42)
                      .withOpacity(selected ? 0.4 : 0.28),
                  blurRadius: selected ? 22 : 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(
              Icons.center_focus_strong,
              color: AppColors.onPrimary,
              size: 26,
            ),
          ),
          const SizedBox(height: 6),
          // Label Scan
          Text(
            'Scan',
            style: TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected
                  ? AppColors.primary
                  : AppColors.onSurfaceVariant,
              letterSpacing: 0.25,
            ),
          ),
          const SizedBox(height: 3),
          // Indikator pill
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: selected ? 16 : 0,
            height: 3,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ],
      ),
    );
  }
}