import 'dart:async';
import 'package:flutter/foundation.dart';

import '../../../my_plant/domain/care_schedule.dart';
import '../../../my_plant/domain/plant.dart';
import '../../../scan/domain/scan_result.dart';
import '../../data/home_repository.dart';
import '../../data/location_service.dart';
import '../../data/weather_api.dart';
import '../../domain/home_models.dart';
import '../../domain/location_model.dart';
import '../../domain/weather_model.dart';

class HomeProvider extends ChangeNotifier {
  final HomeRepository _repository;
  final WeatherApi _weatherApi;
  final LocationService _locationService;

  HomeProvider({
    HomeRepository? repository,
    WeatherApi? weatherApi,
    LocationService? locationService,
  })  : _repository = repository ?? HomeRepository(),
        _weatherApi = weatherApi ?? WeatherApi(),
        _locationService = locationService ?? LocationService();

  // ===== Lokasi =====
  LocationStatus _locationStatus = LocationStatus.unknown;
  UserLocation? _location;
  bool _locationBusy = false;

  // ===== Cuaca =====
  WeatherModel? _weather;
  bool _weatherLoading = false;
  String? _weatherError;

  // ===== Tanaman =====
  List<Plant> _plants = [];
  bool _plantsLoaded = false;
  String? _plantsError;

  // ===== Jadwal (listener per tanaman) =====
  final Map<String, List<CareSchedule>> _schedules = {};
  final Map<String, StreamSubscription<List<CareSchedule>>> _scheduleSubs = {};
  List<TodayTask> _tasks = [];

  // ===== Scan =====
  List<ScanResult> _scans = [];

  StreamSubscription<List<Plant>>? _plantSub;
  StreamSubscription<List<ScanResult>>? _scanSub;
  bool _disposed = false;

  // ===== Getter: lokasi =====
  LocationStatus get locationStatus => _locationStatus;
  bool get locationReady => _locationStatus == LocationStatus.ready;
  String? get locationLabel => _location?.label;

  // ===== Getter: cuaca =====
  WeatherModel? get weather => _weather;
  bool get weatherLoading => _weatherLoading;
  String? get weatherError => _weatherError;

  // ===== Getter: tanaman =====
  bool get plantsLoaded => _plantsLoaded;
  String? get plantsError => _plantsError;
  int get totalPlants => _plants.length;
  int get healthyCount =>
      _plants.where((p) => p.healthGroup == PlantHealthGroup.healthy).length;
  List<Plant> get attentionPlants => _plants
      .where((p) => p.healthGroup == PlantHealthGroup.attention)
      .toList();
  int get attentionCount => attentionPlants.length;

  /// Tanaman yang perlu perhatian diletakkan paling depan.
  List<Plant> get displayPlants {
    final list = [..._plants];
    list.sort((a, b) {
      final ra = a.healthGroup == PlantHealthGroup.attention ? 0 : 1;
      final rb = b.healthGroup == PlantHealthGroup.attention ? 0 : 1;
      if (ra != rb) return ra.compareTo(rb);
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return list.take(10).toList();
  }

  // ===== Getter: jadwal & aktivitas =====
  List<TodayTask> get tasks => _tasks;
  int get pendingTaskCount => _tasks.where((t) => !t.isCompleted).length;

  List<ActivityEntry> get activities {
    final entries = <ActivityEntry>[
      ..._scans.map((s) =>
          ActivityEntry(kind: ActivityKind.scan, time: s.createdAt, scan: s)),
      ..._plants.map((p) => ActivityEntry(
          kind: ActivityKind.plantAdded, time: p.createdAt, plant: p)),
    ]..sort((a, b) => b.time.compareTo(a.time));
    return entries.take(5).toList();
  }

  // ===== Init =====
  /// Lokasi & cuaca dimulai dari layar (agar dialog izin bisa ditampilkan).
  void init() {
    _listenPlants();
    _listenScans();
  }

  void retryPlants() => _listenPlants();

  void _listenPlants() {
    _plantSub?.cancel();
    _plantsError = null;
    _plantSub = _repository.streamPlants().listen(
      (data) {
        _plants = data;
        _plantsLoaded = true;
        _plantsError = null;
        _syncScheduleListeners();
        _rebuildTasks();
      },
      onError: (e) {
        debugPrint('❌ home plants: $e');
        _plantsLoaded = true;
        _plantsError =
            'Gagal memuat tanaman. Periksa koneksi atau izin akses data.';
        _safeNotify();
      },
    );
  }

  void _listenScans() {
    _scanSub?.cancel();
    _scanSub = _repository.streamRecentScans().listen(
      (data) {
        _scans = data;
        _safeNotify();
      },
      onError: (e) => debugPrint('❌ home scans: $e'),
    );
  }

  /// Pasang listener jadwal untuk tiap tanaman, lepas yang sudah dihapus.
  void _syncScheduleListeners() {
    final ids = _plants.take(30).map((p) => p.id).toSet();

    for (final id
        in _scheduleSubs.keys.where((id) => !ids.contains(id)).toList()) {
      _scheduleSubs.remove(id)?.cancel();
      _schedules.remove(id);
    }

    for (final id in ids) {
      if (_scheduleSubs.containsKey(id)) continue;
      _scheduleSubs[id] = _repository.streamSchedules(id).listen(
        (list) {
          _schedules[id] = list;
          _rebuildTasks();
        },
        onError: (e) => debugPrint('⚠️ jadwal $id: $e'),
      );
    }
  }

  void _rebuildTasks() {
    final today = DateTime.now();
    final names = {for (final p in _plants) p.id: p.name};
    final tasks = <TodayTask>[];

    _schedules.forEach((plantId, list) {
      final name = names[plantId];
      if (name == null) return;
      for (final s in list) {
        if (scheduleOccursOn(s, today)) {
          tasks.add(TodayTask(plantId: plantId, plantName: name, schedule: s));
        }
      }
    });

    tasks.sort(
        (a, b) => a.schedule.reminderTime.compareTo(b.schedule.reminderTime));
    _tasks = tasks;
    _safeNotify();
  }

  // ===== Lokasi & cuaca =====
  Future<void> loadLocationAndWeather({bool requestPermission = true}) async {
    if (_locationBusy) return;
    _locationBusy = true;

    // Jangan kosongkan tampilan cuaca saat refresh
    if (_locationStatus != LocationStatus.ready) {
      _locationStatus = LocationStatus.loading;
      _safeNotify();
    }

    final result =
        await _locationService.getLocation(requestPermission: requestPermission);
    _locationBusy = false;

    if (result.status == LocationStatus.ready) {
      _location = result.location;
      _locationStatus = LocationStatus.ready;
    } else if (result.status == LocationStatus.error && _location != null) {
      _locationStatus = LocationStatus.ready; // gagal sesaat, pakai lokasi terakhir
    } else {
      _locationStatus = result.status;
      _location = null;
      _weather = null;
      _safeNotify();
      return;
    }

    _safeNotify();
    await loadWeather();
  }

  Future<void> loadWeather() async {
    final loc = _location;
    if (loc == null) return;

    _weatherLoading = true;
    _weatherError = null;
    _safeNotify();

    try {
      _weather = await _weatherApi.fetch(
        latitude: loc.latitude,
        longitude: loc.longitude,
      );
    } catch (e) {
      debugPrint('❌ weather: $e');
      _weatherError = 'Cuaca tidak dapat dimuat. Periksa koneksi internet.';
    } finally {
      _weatherLoading = false;
      _safeNotify();
    }
  }

  /// Aksi tombol di kartu cuaca saat lokasi bermasalah.
  Future<void> resolveLocationIssue() async {
    switch (_locationStatus) {
      case LocationStatus.serviceDisabled:
        await _locationService.openLocationSettings();
        break;
      case LocationStatus.deniedForever:
        await _locationService.openAppSettings();
        break;
      default:
        await loadLocationAndWeather(requestPermission: true);
    }
  }

  /// Pull-to-refresh
  Future<void> refresh() => loadLocationAndWeather(requestPermission: true);

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _plantSub?.cancel();
    _scanSub?.cancel();
    for (final s in _scheduleSubs.values) {
      s.cancel();
    }
    _scheduleSubs.clear();
    super.dispose();
  }
}