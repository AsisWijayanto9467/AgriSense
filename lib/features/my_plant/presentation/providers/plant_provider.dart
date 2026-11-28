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
      await _repository.deletePlant(id);
      return true;
    } catch (e) {
      _errorMessage = 'Gagal hapus tanaman: $e';
      debugPrint('❌ deletePlant: $e');
      notifyListeners();
      return false;
    }
  }

  // ==========================================
  // CONDITION
  // ==========================================
  Future<bool> updateCondition(
      String plantId, String? photoBase64, String note) async {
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

  // ==========================================
  // SCHEDULE (DENGAN LOGIKA NOTIFIKASI)
  // ==========================================
  Future<bool> addSchedule(String plantId, CareSchedule schedule) async {
    try {
      await _repository.addSchedule(plantId, schedule);
      try {
        final now = DateTime.now();
        final timeParts = schedule.reminderTime.split(RegExp(r'[: ]'));
        int hour = int.parse(timeParts[0]);
        int minute = int.parse(timeParts[1]);
        
        if (schedule.reminderTime.contains('PM') && hour != 12) hour += 12;
        if (schedule.reminderTime.contains('AM') && hour == 12) hour = 0;

        DateTime scheduledDate = DateTime(
          schedule.startDate.year,
          schedule.startDate.month,
          schedule.startDate.day,
          hour,
          minute,
        );

        if (scheduledDate.isBefore(now) && schedule.scheduleType == 'Daily') {
          scheduledDate = scheduledDate.add(const Duration(days: 1));
        }

        await NotificationHelper.scheduleNotification(
          id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
          title: 'AgriSense Care: ${schedule.activity}',
          body: schedule.notes.isNotEmpty 
              ? schedule.notes 
              : 'Waktunya ${schedule.activity} untuk tanaman Anda.',
          scheduledDate: scheduledDate,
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
      return true;
    } catch (e) {
      _errorMessage = 'Gagal hapus jadwal: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> toggleScheduleStatus(
      String plantId, String scheduleId, bool isCompleted) async {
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