import '../../my_plant/domain/care_schedule.dart';
import '../../my_plant/domain/plant.dart';
import '../../scan/domain/scan_result.dart';

// ===== Status kesehatan tanaman =====
enum PlantHealthGroup { healthy, attention, other }

/// 'Healthy' -> healthy. 'Needs Attention', 'Diseased', 'Critical' -> attention.
PlantHealthGroup healthGroupOf(String status) {
  final s = status.toLowerCase();
  if (s == 'healthy') return PlantHealthGroup.healthy;
  if (s.contains('attention') || s.contains('disease') || s.contains('critical')) {
    return PlantHealthGroup.attention;
  }
  return PlantHealthGroup.other;
}

extension PlantHealthX on Plant {
  PlantHealthGroup get healthGroup => healthGroupOf(healthStatus);
}

// ===== Jadwal perawatan hari ini =====
class TodayTask {
  final String plantId;
  final String plantName;
  final CareSchedule schedule;

  const TodayTask({
    required this.plantId,
    required this.plantName,
    required this.schedule,
  });

  bool get isCompleted => schedule.isCompleted;
}

DateTime _utcDay(DateTime d) => DateTime.utc(d.year, d.month, d.day);

/// Apakah jadwal ini jatuh pada tanggal [day]?
bool scheduleOccursOn(CareSchedule s, DateTime day) {
  final d = _utcDay(day);
  final start = _utcDay(s.startDate);
  if (d.isBefore(start)) return false;

  switch (s.scheduleType) {
    case 'Once':
      return d == start;
    case 'Daily':
      return true;
    default: // Custom
      final t = s.customType.toLowerCase();
      if (t.contains('weekday')) return s.customWeekdays.contains(d.weekday);
      if (t.contains('month')) return s.customMonthlyDate == d.day;
      final interval = s.customInterval < 1 ? 1 : s.customInterval;
      return d.difference(start).inDays % interval == 0;
  }
}

// ===== Aktivitas terbaru =====
enum ActivityKind { scan, plantAdded }

class ActivityEntry {
  final ActivityKind kind;
  final DateTime time;
  final ScanResult? scan;
  final Plant? plant;

  const ActivityEntry({
    required this.kind,
    required this.time,
    this.scan,
    this.plant,
  });
}