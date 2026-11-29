import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/notification_helper.dart';
import '../../domain/care_schedule.dart';
import '../providers/plant_provider.dart';

class AddScheduleScreen extends StatefulWidget {
  final String plantId;
  final String plantName;
  const AddScheduleScreen({
    super.key,
    required this.plantId,
    required this.plantName,
  });

  @override
  State<AddScheduleScreen> createState() => _AddScheduleScreenState();
}

class _AddScheduleScreenState extends State<AddScheduleScreen> {
  String _activity = 'Watering';
  String _type = 'Daily';
  TimeOfDay _time = const TimeOfDay(hour: 7, minute: 0);
  DateTime _date = DateTime.now();
  final _notesCtrl = TextEditingController();
  bool _saving = false;

  // Custom State
  String _customType = 'Every X days';
  int _interval = 2;
  List<int> _weekdays = [1, 4];

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  // Disimpan sebagai "HH:mm" supaya tidak bergantung pada locale HP
  String get _timeString =>
      '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}';

  Future<void> _save() async {
    if (_saving) return;

    if (_type == 'Custom' &&
        _customType == 'Specific weekdays' &&
        _weekdays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih minimal satu hari')),
      );
      return;
    }

    setState(() => _saving = true);

    // Pastikan izin sistem aktif, lalu cek switch di Profile
    var systemOk = await NotificationHelper.areEnabled();
    if (!systemOk) systemOk = await NotificationHelper.requestPermissions();
    final enabled = systemOk &&
        await NotificationHelper.getNotificationsPref() &&
        await NotificationHelper.getAlarmPref();

    final schedule = CareSchedule(
      id: '',
      activity: _activity,
      scheduleType: _type,
      customType: _type == 'Custom' ? _customType : '',
      customInterval: _interval,
      customWeekdays: _weekdays,
      reminderTime: _timeString,
      startDate: _date,
      notes: _notesCtrl.text,
    );

    if (!mounted) return;
    final ok = await context.read<PlantProvider>().addSchedule(
          widget.plantId,
          schedule,
          plantName: widget.plantName,
        );
    if (!mounted) return;
    setState(() => _saving = false);

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(enabled
            ? 'Jadwal dibuat. Pengingat aktif pukul $_timeString'
            : 'Jadwal dibuat, tetapi notifikasi/alarm dimatikan. Aktifkan lewat Profile > Notification Preferences.'),
      ));
      context.pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Gagal membuat jadwal'),
        backgroundColor: AppColors.error,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('New Care Schedule',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: AppColors.background,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Plant',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.outlineVariant),
                ),
                child: Text(widget.plantName,
                    style: const TextStyle(fontWeight: FontWeight.w500)),
              ),
              const SizedBox(height: 16),

              const Text('Care Activity',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Row(children: [
                _buildActivityBtn('Watering', Icons.water_drop),
                const SizedBox(width: 8),
                _buildActivityBtn('Fertilizing', Icons.eco),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                _buildActivityBtn('Pruning', Icons.cut),
                const SizedBox(width: 8),
                _buildActivityBtn('Inspection', Icons.visibility),
              ]),
              const SizedBox(height: 16),

              const Text('Schedule Type',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: ['Once', 'Daily', 'Custom'].map((t) {
                  final sel = _type == t;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: InkWell(
                        onTap: () => setState(() => _type = t),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: sel
                                ? AppColors.primary.withOpacity(0.1)
                                : Colors.transparent,
                            border: Border.all(
                                color: sel
                                    ? AppColors.primary
                                    : AppColors.outline),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            t,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: sel
                                  ? AppColors.primary
                                  : AppColors.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),

              if (_type == 'Custom') ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _customType,
                  decoration: const InputDecoration(
                    labelText: 'Repeat Every',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: AppColors.surface,
                  ),
                  items: ['Every X days', 'Specific weekdays']
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) => setState(() => _customType = v!),
                ),
                if (_customType == 'Every X days') ...[
                  const SizedBox(height: 8),
                  TextField(
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Number of days',
                      hintText: 'e.g. 3',
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: AppColors.surface,
                    ),
                    onChanged: (v) => _interval = int.tryParse(v) ?? 1,
                  ),
                ],
                if (_customType == 'Specific weekdays') ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [1, 2, 3, 4, 5, 6, 7].map((day) {
                      final isSel = _weekdays.contains(day);
                      return FilterChip(
                        label: Text([
                          'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'
                        ][day - 1]),
                        selected: isSel,
                        onSelected: (val) {
                          setState(() {
                            if (val) {
                              _weekdays.add(day);
                            } else {
                              _weekdays.remove(day);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                ],
              ],

              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Reminder Time',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                trailing: TextButton.icon(
                  onPressed: () async {
                    final t = await showTimePicker(
                        context: context, initialTime: _time);
                    if (t != null) setState(() => _time = t);
                  },
                  icon: const Icon(Icons.access_time,
                      color: AppColors.primary),
                  label: Text(_time.format(context),
                      style: const TextStyle(
                          fontSize: 16, color: AppColors.primary)),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Start Date',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                trailing: TextButton.icon(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (d != null) setState(() => _date = d);
                  },
                  icon: const Icon(Icons.calendar_today,
                      color: AppColors.primary),
                  label: Text(DateFormat('d MMM yyyy').format(_date),
                      style: const TextStyle(
                          fontSize: 16, color: AppColors.primary)),
                ),
              ),
              const SizedBox(height: 8),

              const Text('Notes (Optional)',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextField(
                controller: _notesCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Add care instructions...',
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 24),

              ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                  minimumSize: const Size(double.infinity, 52),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Save Schedule',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActivityBtn(String name, IconData icon) {
    final sel = _activity == name;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _activity = name),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: sel
                ? AppColors.primary.withOpacity(0.1)
                : AppColors.surface,
            border: Border.all(
                color: sel ? AppColors.primary : AppColors.outlineVariant),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Icon(icon,
                  color:
                      sel ? AppColors.primary : AppColors.onSurfaceVariant,
                  size: 28),
              const SizedBox(height: 8),
              Text(
                name,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color:
                      sel ? AppColors.primary : AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}