import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final rawName = auth.user?.displayName ?? auth.user?.email ?? 'Petani';
    final firstName = rawName.split(' ').first;

    // Greeting berdasarkan jam
    final hour = DateTime.now().hour;
    String greeting;
    if (hour < 12) {
      greeting = 'Good Morning';
    } else if (hour < 17) {
      greeting = 'Good Afternoon';
    } else {
      greeting = 'Good Evening';
    }

    // Tanggal real-time (English)
    final dateStr = DateFormat('EEEE, d MMM yyyy').format(DateTime.now());

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ===== HEADER =====
            Row(
              children: [
                _UserAvatar(
                  user: auth.user,
                  onTap: () => context.go('/profile'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dateStr,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$greeting, $firstName',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                          letterSpacing: -0.15,
                        ),
                      ),
                    ],
                  ),
                ),
                Stack(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.outline),
                      ),
                      child: const Icon(Icons.notifications_outlined,
                          size: 20, color: AppColors.onSurface),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppColors.healthy,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: AppColors.surface, width: 2),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),

            // ===== WEATHER CARD (placeholder) =====
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF075E42).withOpacity(0.16),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.location_on,
                                    size: 16,
                                    color: AppColors.primaryContainer),
                                SizedBox(width: 6),
                                Text(
                                  'Sleman, Yogyakarta',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primaryContainer,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 4),
                            Row(
                              crossAxisAlignment:
                                  CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  '29°C',
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.onPrimary,
                                    letterSpacing: -0.25,
                                  ),
                                ),
                                SizedBox(width: 10),
                                Text(
                                  'Partly Cloudy',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: AppColors.primaryContainer,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.secondary,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(Icons.wb_cloudy,
                            color: AppColors.onPrimary, size: 28),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(height: 1, color: AppColors.secondary),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _WeatherStat(
                          icon: Icons.water_drop_outlined,
                          label: 'Humidity',
                          value: '74%',
                        ),
                      ),
                      Expanded(
                        child: _WeatherStat(
                          icon: Icons.umbrella_outlined,
                          label: 'Rain Chance',
                          value: '25%',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ===== PLANT OVERVIEW =====
            Row(
              children: [
                Expanded(
                  child: _OverviewCard(
                    icon: Icons.yard_outlined,
                    iconBg: AppColors.primaryContainer,
                    iconColor: AppColors.primary,
                    value: '12',
                    label: 'Total Plants',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _OverviewCard(
                    icon: Icons.eco,
                    iconBg: AppColors.healthyContainer,
                    iconColor: AppColors.onHealthyContainer,
                    value: '9',
                    label: 'Healthy',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _OverviewCard(
                    icon: Icons.warning_amber_rounded,
                    iconBg: AppColors.warningContainer,
                    iconColor: AppColors.onWarningContainer,
                    value: '3',
                    label: 'Attention',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // ===== QUICK ACTIONS =====
            const Text(
              'Quick Actions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _QuickAction(
                    icon: Icons.document_scanner_outlined,
                    label: 'Scan Disease',
                    onTap: () => context.go('/scan'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.psychology_outlined,
                    label: 'Identify Plant',
                    onTap: () => context.go('/scan'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.smart_toy_outlined,
                    label: 'AI Chatbot',
                    onTap: () => context.go('/chatbot'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.add,
                    label: 'Add Plant',
                    isPrimary: true,
                    onTap: () => context.go('/plants'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // ===== MY PLANTS =====
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'My Plants',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                ),
                TextButton(
                  onPressed: () => context.go('/plants'),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'See All',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // ⭐ Tinggi dinaikkan 180 → 200 agar tidak overflow
            SizedBox(
              height: 200,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: const [
                  _PlantCardPlaceholder(
                    name: 'Cabai Rawit',
                    status: 'Healthy',
                    isHealthy: true,
                  ),
                  SizedBox(width: 12),
                  _PlantCardPlaceholder(
                    name: 'Roma Tomato',
                    status: 'Needs Water',
                    isHealthy: false,
                  ),
                  SizedBox(width: 12),
                  _PlantCardPlaceholder(
                    name: 'Bayam Hijau',
                    status: 'Healthy',
                    isHealthy: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ===== TODAY'S CARE =====
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Today's Care",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    '3 tasks',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onPrimaryContainer,
                      letterSpacing: 0.25,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.outlineVariant),
              ),
              child: const Column(
                children: [
                  _CareTask(
                    icon: Icons.water_drop_outlined,
                    iconBg: AppColors.primaryContainer,
                    iconColor: AppColors.primary,
                    title: 'Check Soil Moisture',
                    subtitle: 'Cabai Rawit · 08:00 AM',
                  ),
                  Divider(height: 1, color: AppColors.outlineVariant),
                  _CareTask(
                    icon: Icons.water_drop,
                    iconBg: AppColors.warningContainer,
                    iconColor: AppColors.onWarningContainer,
                    title: 'Watering',
                    subtitle: 'Roma Tomato · 05:00 PM',
                  ),
                  Divider(height: 1, color: AppColors.outlineVariant),
                  _CareTask(
                    icon: Icons.compost_outlined,
                    iconBg: AppColors.healthyContainer,
                    iconColor: AppColors.onHealthyContainer,
                    title: 'Organic Fertilizing',
                    subtitle: 'Bayam Hijau · Completed',
                    completed: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ===== RECENT ACTIVITY =====
            const Text(
              'Recent Activity',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.outlineVariant),
              ),
              child: const Column(
                children: [
                  _ActivityItem(
                    icon: Icons.biotech_outlined,
                    iconBg: AppColors.healthyContainer,
                    iconColor: AppColors.onHealthyContainer,
                    title: 'AI Disease Scan · Cabai Rawit',
                    subtitle: 'Possible early leaf spot (87%) · Yesterday',
                  ),
                  Divider(height: 1, color: AppColors.outlineVariant),
                  _ActivityItem(
                    icon: Icons.photo_camera_outlined,
                    iconBg: AppColors.surfaceContainer,
                    iconColor: AppColors.onSurfaceVariant,
                    title: 'Condition Photo Logged',
                    subtitle: 'Cabai Rawit · 25 Nov 2026',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// WIDGET BANTU
// ============================================================

// ⭐ Avatar — pakai Base64 (photoBase64) dari Firestore
class _UserAvatar extends StatelessWidget {
  final dynamic user;
  final VoidCallback onTap;

  const _UserAvatar({required this.user, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final b64 = user?.photoBase64 as String?;
    final displayName = (user?.displayName ?? user?.email ?? 'A') as String;
    final initial = displayName.trim().isNotEmpty
        ? displayName.trim()[0].toUpperCase()
        : 'A';

    Uint8List? bytes;
    if (b64 != null && b64.isNotEmpty) {
      try {
        bytes = base64Decode(b64);
      } catch (_) {}
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primaryContainer, width: 2),
          color: AppColors.primaryContainer,
        ),
        child: ClipOval(
          child: bytes != null
              ? Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true)
              : Center(
                  child: Text(
                    initial,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _WeatherStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _WeatherStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primaryContainer),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.primaryContainer,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.onPrimary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _OverviewCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String value;
  final String label;

  const _OverviewCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF075E42).withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurface,
              letterSpacing: -0.15,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isPrimary;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.outlineVariant),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF075E42).withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isPrimary
                    ? AppColors.primary
                    : AppColors.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 20,
                color: isPrimary ? AppColors.onPrimary : AppColors.primary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurface,
                letterSpacing: 0.25,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ⭐ Plant Card — diperbaiki agar tidak overflow
class _PlantCardPlaceholder extends StatelessWidget {
  final String name;
  final String status;
  final bool isHealthy;

  const _PlantCardPlaceholder({
    required this.name,
    required this.status,
    required this.isHealthy,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 176,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF075E42).withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min, // ⭐ cegah ekspansi berlebih
        children: [
          // Gambar placeholder — diturunkan 112 → 100
          Container(
            height: 100,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Center(
              child: Icon(Icons.eco, size: 40, color: AppColors.primary),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurface,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: isHealthy
                  ? AppColors.healthyContainer
                  : AppColors.warningContainer,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: isHealthy ? AppColors.healthy : AppColors.warning,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    status,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isHealthy
                          ? AppColors.onHealthyContainer
                          : AppColors.onWarningContainer,
                      letterSpacing: 0.25,
                      height: 1.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CareTask extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool completed;

  const _CareTask({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.completed = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            completed ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 20,
            color: completed ? AppColors.primary : AppColors.outline,
          ),
        ],
      ),
    );
  }
}

class _ActivityItem extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;

  const _ActivityItem({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                    letterSpacing: 0.2,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right,
              size: 18, color: AppColors.onSurfaceVariant),
        ],
      ),
    );
  }
}