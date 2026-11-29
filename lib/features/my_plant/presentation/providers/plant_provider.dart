import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/plant_repository.dart';
import '../../domain/plant.dart';
import '../../domain/care_schedule.dart';
import '../../domain/growth_recored.dart';
import '../../../../core/utils/notification_helper.dart';

class PlantProvider extends ChangeNotifier {
  final PlantRepository _repository;

  PlantProvider({PlantRepository? repository})
    : _repository = repository ?? PlantRepository();

  PlantRepository get repository => _repository;

  List<Plant> _plants = [];
  bool _isLoading = false;
  String? _errorMessage;
  StreamSubscription<List<Plant>>? _sub;

  List<Plant> get plants => _plants;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // ==========================================
  // MAIN PLANTS STREAM
  // ==========================================
  void startListening() {
    _sub?.cancel();
    _isLoading = true;
    notifyListeners();

    _sub = _repository.streamPlants().listen(
      (data) {
        _plants = data;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (e) {
        _isLoading = false;
        _errorMessage = 'Gagal memuat tanaman: $e';
        debugPrint('❌ streamPlants: $e');
        notifyListeners();
      },
    );
  }

  // ==========================================
  // PLANT CRUD
  // ==========================================
  Future<bool> addPlant({
    required String name,
    required String category,
    required int quantity,
    required String location,
    required String notes,
    required String healthStatus, // ⭐ TAMBAHAN
    String? photoBase64,
  }) async {
    try {
      final plant = Plant(
        id: '',
        userId: '',
        name: name.trim(),
        category: category,
        quantity: quantity,
        location: location.trim(),
        notes: notes.trim(),
        photoBase64: photoBase64,
        healthStatus: healthStatus, // ⭐ GUNAKAN PARAMETER
        plantedAt: DateTime.now(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await _repository.addPlant(plant);
      return true;
    } catch (e) {
      _errorMessage = 'Gagal tambah tanaman: $e';
      debugPrint('❌ addPlant: $e');
      notifyListeners();
      return false;
    }
  }

  // ⭐ METHOD UPDATE BARU
  Future<bool> updatePlant(Plant plant) async {
    try {
      await _repository.updatePlant(plant);
      return true;
    } catch (e) {
      _errorMessage = 'Gagal update tanaman: $e';
      debugPrint('❌ updatePlant: $e');
      notifyListeners();
      return false;
    }
  }

  Future<bool> deletePlant(String id) async {
    try {
      // batalkan semua notifikasi milik tanaman ini
      try {
        final schedules = await _repository.getSchedules(id);
        for (final s in schedules) {
          await NotificationHelper.cancelSchedule(s.id);
        }
      } catch (e) {
        debugPrint('⚠️ Gagal membatalkan notifikasi tanaman: $e');
      }
      await _repository.deletePlant(id);
      return true;
    } catch (e) {
      _errorMessage = 'Gagal hapus tanaman: $e';
      debugPrint('❌ deletePlant: $e');
      notifyListeners();
      return false;
    }
  }

  // ⭐ plantName sekarang diperlukan
  Future<bool> addSchedule(
    String plantId,
    CareSchedule schedule, {
    required String plantName,
  }) async {
    try {
      final scheduleId = await _repository.addSchedule(plantId, schedule);
      try {
        await NotificationHelper.scheduleCare(
          scheduleId: scheduleId,
          plantName: plantName,
          schedule: schedule,
        );
      } catch (e) {
        debugPrint('⚠️ Gagal menjadwalkan notifikasi: $e');
      }
      return true;
    } catch (e) {
      _errorMessage = 'Gagal tambah jadwal: $e';
      debugPrint('❌ addSchedule: $e');
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteSchedule(String plantId, String scheduleId) async {
    try {
      await _repository.deleteSchedule(plantId, scheduleId);
      await NotificationHelper.cancelSchedule(scheduleId); // ⭐ BARU
      return true;
    } catch (e) {
      _errorMessage = 'Gagal hapus jadwal: $e';
      notifyListeners();
      return false;
    }
  }

  /// ⭐ BARU: sinkronkan ulang semua notifikasi dengan data Firestore.
  /// Dipanggil saat Home dibuka (memperbarui jadwal "Every X days" dan pulih setelah login ulang).
  Future<void> rescheduleAllNotifications() async {
    try {
      if (!await NotificationHelper.areEnabled()) return;
      final items = await _repository.getAllSchedules();
      for (final item in items) {
        await NotificationHelper.scheduleCare(
          scheduleId: item.schedule.id,
          plantName: item.plant.name,
          schedule: item.schedule,
        );
      }
    } catch (e) {
      debugPrint('⚠️ rescheduleAll: $e');
    }
  }

  // ==========================================
  // CONDITION
  // ==========================================
  Future<bool> updateCondition(
    String plantId,
    String? photoBase64,
    String note,
  ) async {
    try {
      await _repository.updateCondition(plantId, photoBase64, note);
      return true;
    } catch (e) {
      _errorMessage = 'Gagal update kondisi: $e';
      debugPrint('❌ updateCondition: $e');
      notifyListeners();
      return false;
    }
  }


  Future<bool> toggleScheduleStatus(
    String plantId,
    String scheduleId,
    bool isCompleted,
  ) async {
    try {
      await _repository.toggleScheduleStatus(plantId, scheduleId, isCompleted);
      return true;
    } catch (e) {
      _errorMessage = 'Gagal update status jadwal: $e';
      notifyListeners();
      return false;
    }
  }

  // ==========================================
  // GROWTH
  // ==========================================
  Future<bool> addGrowthRecord(String plantId, GrowthRecord record) async {
    try {
      await _repository.addGrowthRecord(plantId, record);
      return true;
    } catch (e) {
      _errorMessage = 'Gagal tambah rekaman: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteGrowthRecord(String plantId, String recordId) async {
    try {
      await _repository.deleteGrowthRecord(plantId, recordId);
      return true;
    } catch (e) {
      _errorMessage = 'Gagal hapus rekaman: $e';
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
