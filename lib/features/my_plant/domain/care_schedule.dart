import 'package:cloud_firestore/cloud_firestore.dart';

class CareSchedule {
  final String id;
  final String activity;
  final String scheduleType; // Once, Daily, Custom
  final String customType; // Every X days, Specific weekdays, Monthly
  final int customInterval; // e.g. 3 (for every 3 days)
  final List<int> customWeekdays; // 1=Mon, 7=Sun
  final int customMonthlyDate; // e.g. 1 (for 1st of month)
  final String reminderTime; // e.g. "07:00"
  final DateTime startDate;
  final String notes;
  final bool isCompleted;

  CareSchedule({
    required this.id,
    required this.activity,
    required this.scheduleType,
    this.customType = '',
    this.customInterval = 1,
    this.customWeekdays = const [],
    this.customMonthlyDate = 1,
    required this.reminderTime,
    required this.startDate,
    required this.notes,
    this.isCompleted = false,
  });

  factory CareSchedule.fromMap(String id, Map<String, dynamic> map) {
    return CareSchedule(
      id: id,
      activity: map['activity'] ?? 'Watering',
      scheduleType: map['scheduleType'] ?? 'Once',
      customType: map['customType'] ?? '',
      customInterval: map['customInterval'] ?? 1,
      customWeekdays: List<int>.from(map['customWeekdays'] ?? []),
      customMonthlyDate: map['customMonthlyDate'] ?? 1,
      reminderTime: map['reminderTime'] ?? '08:00',
      startDate: (map['startDate'] as Timestamp).toDate(),
      notes: map['notes'] ?? '',
      isCompleted: map['isCompleted'] ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
        'activity': activity,
        'scheduleType': scheduleType,
        'customType': customType,
        'customInterval': customInterval,
        'customWeekdays': customWeekdays,
        'customMonthlyDate': customMonthlyDate,
        'reminderTime': reminderTime,
        'startDate': Timestamp.fromDate(startDate),
        'notes': notes,
        'isCompleted': isCompleted,
      };
}