import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../my_plant/domain/plant.dart';
import '../../domain/home_models.dart';
import '../../domain/location_model.dart';
import '../../domain/weather_model.dart';
import '../providers/home_provider.dart';

import '../../../../core/utils/notification_helper.dart';
import '../../../my_plant/presentation/providers/plant_provider.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => HomeProvider()..init(),
      child: const _HomeView(),
    );
  }
}

class _HomeView extends StatefulWidget {
  const _HomeView();

  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView> with WidgetsBindingObserver {
  bool _dialogShown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrapLocation());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Kembali dari pengaturan: cek ulang lokasi (tanpa memunculkan dialog izin lagi)
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !mounted) return;
    final home = context.read<HomeProvider>();
    if (!home.locationReady && home.locationStatus != LocationStatus.loading) {
      home.loadLocationAndWeather(requestPermission: false);
    }
  }

  Future<void> _bootstrapLocation() async {
    // 1) izin notifikasi (hanya bila belum dimatikan dari Profile)
    if (await NotificationHelper.getNotificationsPref()) {
      await NotificationHelper.requestPermissions();
    }
    if (!mounted) return;

    // 2) sinkronkan ulang semua pengingat (tanpa menunggu)
    context.read<PlantProvider>().rescheduleAllNotifications();

    // 3) izin lokasi
    final home = context.read<HomeProvider>();
    await home.loadLocationAndWeather();
    if (!mounted) return;
    await _promptLocationIfNeeded(home);
  }

  Future<void> _promptLocationIfNeeded(HomeProvider home) async {
    final status = home.locationStatus;
    if (_dialogShown) return;
    if (status != LocationStatus.serviceDisabled &&
        status != LocationStatus.deniedForever) {
      return;
    }
    _dialogShown = true;

    final isService = status == LocationStatus.serviceDisabled;
    final open = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(
          Icons.location_on_outlined,
          color: AppColors.primary,
          size: 36,
        ),
        title: Text(
          isService ? 'Aktifkan Lokasi' : 'Izin Lokasi Diblokir',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        content: Text(
          isService
              ? 'Nyalakan lokasi (GPS) perangkatmu agar AgriSense bisa menampilkan cuaca sesuai tempatmu.'
              : 'Izin lokasi ditolak permanen. Buka pengaturan aplikasi dan izinkan akses lokasi untuk melihat cuaca di tempatmu.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, height: 1.5),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Nanti'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              elevation: 0,
              shape: const StadiumBorder(),
            ),
            child: Text(isService ? 'Aktifkan Lokasi' : 'Buka Pengaturan'),
          ),
        ],
      ),
    );

    if (open == true) await home.resolveLocationIssue();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final home = context.watch<HomeProvider>();

    final rawName = auth.user?.displayName ?? auth.user?.email ?? 'Petani';
    final firstName = rawName.split(' ').first;

    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good Morning'
        : hour < 17
        ? 'Good Afternoon'
        : 'Good Evening';
    final dateStr = DateFormat('EEEE, d MMM yyyy').format(DateTime.now());

    final plants = home.displayPlants;
    final tasks = home.tasks;
    final activities = home.activities;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: home.refresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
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
                        child: const Icon(
                          Icons.notifications_outlined,
                          size: 20,
                          color: AppColors.onSurface,
                        ),
                      ),
                      if (home.pendingTaskCount > 0)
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
                                color: AppColors.surface,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // ===== WEATHER =====
              _WeatherCard(home: home),
              const SizedBox(height: 24),

              // ===== PLANT OVERVIEW =====
              Row(
                children: [
                  Expanded(
                    child: _OverviewCard(
                      icon: Icons.yard_outlined,
                      iconBg: AppColors.primaryContainer,
                      iconColor: AppColors.primary,
                      value: home.plantsLoaded ? '${home.totalPlants}' : '–',
                      label: 'Total Plants',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _OverviewCard(
                      icon: Icons.eco,
                      iconBg: AppColors.healthyContainer,
                      iconColor: AppColors.onHealthyContainer,
                      value: home.plantsLoaded ? '${home.healthyCount}' : '–',
                      label: 'Healthy',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _OverviewCard(
                      icon: Icons.warning_amber_rounded,
                      iconBg: AppColors.warningContainer,
                      iconColor: AppColors.onWarningContainer,
                      value: home.plantsLoaded ? '${home.attentionCount}' : '–',
                      label: 'Attention',
                    ),
                  ),
                ],
              ),

              // ===== BANNER TANAMAN BUTUH PERHATIAN =====
              if (home.attentionCount > 0) ...[
                const SizedBox(height: 12),
                _AttentionBanner(
                  plants: home.attentionPlants,
                  onTap: () => context.go('/plants'),
                ),
              ],
              const SizedBox(height: 24),

              // ===== QUICK ACTIONS =====
              const _SectionTitle('Quick Actions'),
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
                      onTap: () => context.push('/plants/add'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // ===== MY PLANTS =====
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const _SectionTitle('My Plants'),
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
              if (!home.plantsLoaded)
                const SizedBox(
                  height: 120,
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                )
              else if (home.plantsError != null && plants.isEmpty)
                _EmptyBox(
                  icon: Icons.cloud_off_outlined,
                  message: home.plantsError!,
                  actionLabel: 'Coba lagi',
                  onAction: home.retryPlants,
                )
              else if (plants.isEmpty)
                _EmptyBox(
                  icon: Icons.yard_outlined,
                  message: 'Belum ada tanaman. Tambahkan tanaman pertamamu!',
                  actionLabel: 'Add Plant',
                  onAction: () => context.push('/plants/add'),
                )
              else
                SizedBox(
                  height: 200,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: plants.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (context, i) => _PlantCard(
                      plant: plants[i],
                      onTap: () => context.go('/plants'),
                    ),
                  ),
                ),
              const SizedBox(height: 24),

              // ===== TODAY'S CARE =====
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const _SectionTitle("Today's Care"),
                  if (tasks.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        home.pendingTaskCount == 0
                            ? 'All done'
                            : '${home.pendingTaskCount} pending',
                        style: const TextStyle(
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
              if (tasks.isEmpty)
                const _EmptyBox(
                  icon: Icons.event_available_outlined,
                  message: 'Tidak ada jadwal perawatan untuk hari ini.',
                )
              else
                _ListCard(
                  children: [
                    for (var i = 0; i < tasks.length; i++) ...[
                      if (i > 0)
                        const Divider(
                          height: 1,
                          color: AppColors.outlineVariant,
                        ),
                      _CareTask(task: tasks[i]),
                    ],
                  ],
                ),
              const SizedBox(height: 24),

              // ===== RECENT ACTIVITY =====
              const _SectionTitle('Recent Activity'),
              const SizedBox(height: 8),
              if (activities.isEmpty)
                const _EmptyBox(
                  icon: Icons.history,
                  message: 'Belum ada aktivitas.',
                )
              else
                _ListCard(
                  children: [
                    for (var i = 0; i < activities.length; i++) ...[
                      if (i > 0)
                        const Divider(
                          height: 1,
                          color: AppColors.outlineVariant,
                        ),
                      _ActivityTile(entry: activities[i]),
                    ],
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// HELPER
// ============================================================

String _whenLabel(DateTime t) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(t.year, t.month, t.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Today, ${DateFormat('HH:mm').format(t)}';
  if (diff == 1) return 'Yesterday';
  return DateFormat('d MMM yyyy').format(t);
}

class _Condition {
  final String label;
  final IconData icon;
  const _Condition(this.label, this.icon);
}

/// Kode cuaca WMO (Open-Meteo) -> label & ikon
_Condition _conditionFor(int code, bool isDay) {
  final clearIcon = isDay ? Icons.wb_sunny : Icons.nightlight_round;
  if (code == 0) return _Condition('Clear Sky', clearIcon);
  if (code == 1) return _Condition('Mostly Clear', clearIcon);
  if (code == 2) return const _Condition('Partly Cloudy', Icons.wb_cloudy);
  if (code == 3) return const _Condition('Overcast', Icons.cloud);
  if (code == 45 || code == 48) return const _Condition('Foggy', Icons.foggy);
  if (code >= 51 && code <= 57) {
    return const _Condition('Drizzle', Icons.grain);
  }
  if (code >= 61 && code <= 67) {
    return const _Condition('Rain', Icons.water_drop);
  }
  if (code >= 71 && code <= 77) {
    return const _Condition('Snow', Icons.ac_unit);
  }
  if (code >= 80 && code <= 82) {
    return const _Condition('Rain Showers', Icons.umbrella);
  }
  if (code == 85 || code == 86) {
    return const _Condition('Snow Showers', Icons.ac_unit);
  }
  if (code >= 95) return const _Condition('Thunderstorm', Icons.thunderstorm);
  return const _Condition('Cloudy', Icons.cloud);
}

class _StatusStyle {
  final Color bg;
  final Color fg;
  final Color dot;
  const _StatusStyle(this.bg, this.fg, this.dot);
}

_StatusStyle _statusStyleFor(String status) {
  final s = status.toLowerCase();
  if (s == 'healthy') {
    return const _StatusStyle(
      AppColors.healthyContainer,
      AppColors.onHealthyContainer,
      AppColors.healthy,
    );
  }
  if (s.contains('disease') || s.contains('critical')) {
    return _StatusStyle(
      AppColors.error.withOpacity(0.12),
      AppColors.error,
      AppColors.error,
    );
  }
  return const _StatusStyle(
    AppColors.warningContainer,
    AppColors.onWarningContainer,
    AppColors.warning,
  );
}

// ============================================================
// WIDGET: CUACA
// ============================================================

class _WeatherCard extends StatelessWidget {
  final HomeProvider home;
  const _WeatherCard({required this.home});

  @override
  Widget build(BuildContext context) {
    final w = home.weather;
    final status = home.locationStatus;

    Widget content;
    if (status == LocationStatus.unknown || status == LocationStatus.loading) {
      content = const _WeatherLoading(message: 'Mencari lokasimu...');
    } else if (status != LocationStatus.ready) {
      content = _LocationPrompt(
        status: status,
        onAction: home.resolveLocationIssue,
      );
    } else if (w == null && home.weatherLoading) {
      content = const _WeatherLoading(message: 'Memuat cuaca...');
    } else if (w == null) {
      content = SizedBox(
        height: 120,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              home.weatherError ?? 'Cuaca tidak tersedia.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.primaryContainer,
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: home.loadWeather,
              icon: const Icon(
                Icons.refresh,
                size: 16,
                color: AppColors.onPrimary,
              ),
              label: const Text(
                'Coba lagi',
                style: TextStyle(color: AppColors.onPrimary),
              ),
            ),
          ],
        ),
      );
    } else {
      content = _WeatherContent(weather: w, locationLabel: home.locationLabel);
    }

    return Container(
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
      child: content,
    );
  }
}

class _WeatherLoading extends StatelessWidget {
  final String message;
  const _WeatherLoading({required this.message});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 120,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: AppColors.onPrimary),
          const SizedBox(height: 12),
          Text(
            message,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.primaryContainer,
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationPrompt extends StatelessWidget {
  final LocationStatus status;
  final VoidCallback onAction;

  const _LocationPrompt({required this.status, required this.onAction});

  @override
  Widget build(BuildContext context) {
    IconData icon;
    String title;
    String message;
    String button;

    switch (status) {
      case LocationStatus.serviceDisabled:
        icon = Icons.location_off_outlined;
        title = 'Lokasi perangkat mati';
        message = 'Aktifkan GPS agar cuaca yang tampil sesuai tempatmu.';
        button = 'Aktifkan Lokasi';
        break;
      case LocationStatus.deniedForever:
        icon = Icons.lock_outline;
        title = 'Izin lokasi diblokir';
        message = 'Buka pengaturan aplikasi lalu izinkan akses lokasi.';
        button = 'Buka Pengaturan';
        break;
      case LocationStatus.denied:
        icon = Icons.location_searching;
        title = 'Izin lokasi diperlukan';
        message = 'Izinkan akses lokasi untuk melihat cuaca di tempatmu.';
        button = 'Izinkan Lokasi';
        break;
      default:
        icon = Icons.wrong_location_outlined;
        title = 'Lokasi tidak ditemukan';
        message = 'Pastikan GPS aktif dan sinyal baik, lalu coba lagi.';
        button = 'Coba Lagi';
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 36, color: AppColors.primaryContainer),
        const SizedBox(height: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.onPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.primaryContainer,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: onAction,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryContainer,
            foregroundColor: AppColors.primary,
            elevation: 0,
            shape: const StadiumBorder(),
          ),
          child: Text(
            button,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _WeatherContent extends StatelessWidget {
  final WeatherModel weather;
  final String? locationLabel;

  const _WeatherContent({required this.weather, this.locationLabel});

  @override
  Widget build(BuildContext context) {
    final cond = _conditionFor(weather.weatherCode, weather.isDay);

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ⭐ DIPERBAIKI: memakai nama tempat dari GPS, bukan konstanta statis
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on,
                        size: 16,
                        color: AppColors.primaryContainer,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          locationLabel ?? 'Lokasi saat ini',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryContainer,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '${weather.temperature.round()}°C',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onPrimary,
                          letterSpacing: -0.25,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          cond.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.primaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Feels like ${weather.apparentTemperature.round()}° · '
                    'H ${weather.tempMax.round()}° L ${weather.tempMin.round()}°',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.primaryContainer,
                    ),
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
              child: Icon(cond.icon, color: AppColors.onPrimary, size: 28),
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
                value: '${weather.humidity}%',
              ),
            ),
            Expanded(
              child: _WeatherStat(
                icon: Icons.umbrella_outlined,
                label: 'Rain',
                value: '${weather.rainChance}%',
              ),
            ),
            Expanded(
              child: _WeatherStat(
                icon: Icons.air,
                label: 'Wind',
                value: '${weather.windSpeed.round()} km/h',
              ),
            ),
          ],
        ),
        if (weather.hourly.length >= 3) ...[
          const SizedBox(height: 12),
          Container(height: 1, color: AppColors.secondary),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final h in weather.hourly.take(5))
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        DateFormat('HH:mm').format(h.time),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.primaryContainer,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Icon(
                        _conditionFor(h.weatherCode, true).icon,
                        size: 18,
                        color: AppColors.onPrimary,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${h.temperature.round()}°',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.tips_and_updates_outlined,
                size: 16,
                color: AppColors.onPrimary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  weather.careTip,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.onPrimary,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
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
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.primaryContainer,
                ),
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================
// WIDGET: UMUM
// ============================================================

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: AppColors.onSurface,
      ),
    );
  }
}

class _ListCard extends StatelessWidget {
  final List<Widget> children;
  const _ListCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(children: children),
    );
  }
}

class _EmptyBox extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _EmptyBox({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(icon, size: 32, color: AppColors.onSurfaceVariant),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: onAction,
              child: Text(
                actionLabel!,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AttentionBanner extends StatelessWidget {
  final List<Plant> plants;
  final VoidCallback onTap;

  const _AttentionBanner({required this.plants, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final names = plants.take(3).map((p) => p.name).join(', ');
    final extra = plants.length > 3 ? ' +${plants.length - 3} more' : '';
    final noun = plants.length == 1 ? 'plant needs' : 'plants need';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.warningContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              size: 20,
              color: AppColors.onWarningContainer,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${plants.length} $noun attention: $names$extra',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onWarningContainer,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: 18,
              color: AppColors.onWarningContainer,
            ),
          ],
        ),
      ),
    );
  }
}

/// Gambar Base64 yang di-decode sekali saja (tidak setiap rebuild).
class _Base64Image extends StatefulWidget {
  final String? data;
  final Widget fallback;
  final BoxFit fit;

  const _Base64Image({
    required this.data,
    required this.fallback,
    this.fit = BoxFit.cover,
  });

  @override
  State<_Base64Image> createState() => _Base64ImageState();
}

class _Base64ImageState extends State<_Base64Image> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _decode();
  }

  @override
  void didUpdateWidget(covariant _Base64Image oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data != widget.data) _decode();
  }

  void _decode() {
    final d = widget.data;
    if (d == null || d.isEmpty) {
      _bytes = null;
      return;
    }
    try {
      _bytes = base64Decode(d);
    } catch (_) {
      _bytes = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_bytes == null) return widget.fallback;
    return Image.memory(
      _bytes!,
      fit: widget.fit,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => widget.fallback,
    );
  }
}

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
          child: _Base64Image(
            data: b64,
            fallback: Center(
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
      ),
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

// ============================================================
// WIDGET: TANAMAN, JADWAL, AKTIVITAS
// ============================================================

class _PlantCard extends StatelessWidget {
  final Plant plant;
  final VoidCallback onTap;

  const _PlantCard({required this.plant, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final style = _statusStyleFor(plant.healthStatus);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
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
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 100,
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: _Base64Image(
                data: plant.photoBase64,
                fallback: const Center(
                  child: Icon(Icons.eco, size: 40, color: AppColors.primary),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              plant.name,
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
                color: style.bg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: style.dot,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      plant.healthStatus,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: style.fg,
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
      ),
    );
  }
}

class _CareTask extends StatelessWidget {
  final TodayTask task;
  const _CareTask({required this.task});

  @override
  Widget build(BuildContext context) {
    final activity = task.schedule.activity;
    final a = activity.toLowerCase();

    IconData icon = Icons.task_alt;
    Color bg = AppColors.surfaceContainer;
    Color fg = AppColors.onSurfaceVariant;

    if (a.contains('water') || a.contains('moist')) {
      icon = Icons.water_drop_outlined;
      bg = AppColors.primaryContainer;
      fg = AppColors.primary;
    } else if (a.contains('fertil')) {
      icon = Icons.compost_outlined;
      bg = AppColors.healthyContainer;
      fg = AppColors.onHealthyContainer;
    } else if (a.contains('prun') ||
        a.contains('pest') ||
        a.contains('spray')) {
      icon = Icons.content_cut;
      bg = AppColors.warningContainer;
      fg = AppColors.onWarningContainer;
    }

    final done = task.isCompleted;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: fg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                    decoration: done ? TextDecoration.lineThrough : null,
                  ),
                ),
                Text(
                  '${task.plantName} · ${done ? 'Completed' : task.schedule.reminderTime}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            done ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 20,
            color: done ? AppColors.primary : AppColors.outline,
          ),
        ],
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  final ActivityEntry entry;
  const _ActivityTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    final when = _whenLabel(entry.time);

    IconData icon;
    Color bg;
    Color fg;
    String title;
    String subtitle;
    VoidCallback onTap;

    if (entry.kind == ActivityKind.scan && entry.scan != null) {
      final scan = entry.scan!;
      final isDisease = scan.mode == 'disease';
      icon = isDisease ? Icons.biotech_outlined : Icons.psychology_outlined;
      bg = AppColors.healthyContainer;
      fg = AppColors.onHealthyContainer;
      title =
          '${isDisease ? 'AI Disease Scan' : 'Plant Identification'} · ${scan.plantName}';
      subtitle = isDisease
          ? '${scan.primaryFinding} (${scan.confidence}%) · $when'
          : '${scan.scientificName} (${scan.confidence}%) · $when';
      onTap = () => context.push('/scan/result', extra: scan);
    } else {
      final plant = entry.plant!;
      icon = Icons.yard_outlined;
      bg = AppColors.primaryContainer;
      fg = AppColors.primary;
      title = 'Plant Added · ${plant.name}';
      subtitle = '${plant.category} · $when';
      onTap = () => context.go('/plants');
    }

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: fg),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurface,
                      letterSpacing: 0.2,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: 18,
              color: AppColors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
