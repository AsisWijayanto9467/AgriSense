import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../domain/plant.dart';
import '../../domain/care_schedule.dart';
import '../providers/plant_provider.dart';
import '../../domain/growth_recored.dart'; 

class PlantDetailScreen extends StatefulWidget {
  final String plantId;
  const PlantDetailScreen({super.key, required this.plantId});

  @override
  State<PlantDetailScreen> createState() => _PlantDetailScreenState();
}

class _PlantDetailScreenState extends State<PlantDetailScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlantProvider>();
    final plant = provider.plants.firstWhere(
      (p) => p.id == widget.plantId,
      orElse: () => _dummyEmpty(),
    );

    if (plant.id.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
            onPressed: () => context.pop(),
          ),
        ),
        body: const Center(child: Text('Tanaman tidak ditemukan')),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
          onPressed: () => context.pop(),
        ),
        title: Text(
          plant.name,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        actions: [
          // ⭐ TOMBOL EDIT BARU
          IconButton(
            icon: const Icon(Icons.edit_outlined, color: AppColors.onSurface),
            onPressed: () => context.push('/plants/${plant.id}/edit'),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppColors.onSurface),
            onPressed: () => _confirmDelete(context, plant),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ===== HERO CARD =====
              _buildHeroCard(plant),
              const SizedBox(height: 16),

              // ===== ⭐ 4 STATS CARD (2x2) =====
              StreamBuilder<List<GrowthRecord>>(
                stream: context.read<PlantProvider>().repository.streamGrowths(plant.id),
                builder: (context, snapshot) {
                  GrowthRecord? latestGrowth;
                  if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                    latestGrowth = snapshot.data!.first;
                  }

                  String lastCheckValue = '-';
                  if (latestGrowth != null) {
                    lastCheckValue = DateFormat('d MMM, HH:mm').format(latestGrowth.recordedAt);
                  } else if (plant.updatedAt != null) {
                    lastCheckValue = DateFormat('d MMM, HH:mm').format(plant.updatedAt);
                  }

                  return Column(
                    children: [
                      // Baris 1
                      Row(
                        children: [
                          Expanded(
                            child: _StatCard(
                              icon: Icons.yard_outlined,
                              iconBg: AppColors.primaryContainer,
                              iconColor: AppColors.primary,
                              label: 'Quantity',
                              value: '${plant.quantity} Plants',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _StatCard(
                              icon: Icons.hourglass_top,
                              iconBg: AppColors.primaryContainer,
                              iconColor: AppColors.primary,
                              label: 'Plant Age',
                              value: '${plant.ageInDays} Days',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      // Baris 2
                      Row(
                        children: [
                          Expanded(
                            child: _StatCard(
                              icon: Icons.verified,
                              // ⭐ WARNA DINAMIS BERDASARKAN STATUS
                              iconBg: plant.healthStatus == 'Healthy'
                                  ? AppColors.healthyContainer
                                  : plant.healthStatus == 'Needs Attention'
                                      ? AppColors.warningContainer
                                      : plant.healthStatus == 'Diseased'
                                          ? AppColors.errorContainer
                                          : const Color(0xFF931D1D),
                              iconColor: plant.healthStatus == 'Healthy'
                                  ? AppColors.onHealthyContainer
                                  : plant.healthStatus == 'Needs Attention'
                                      ? AppColors.onWarningContainer
                                      : plant.healthStatus == 'Diseased'
                                          ? AppColors.onErrorContainer
                                          : Colors.white,
                              label: 'Health Status',
                              value: plant.healthStatus,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _StatCard(
                              icon: Icons.photo_camera_outlined,
                              iconBg: AppColors.surfaceContainer,
                              iconColor: AppColors.onSurfaceVariant,
                              label: 'Last Check',
                              value: lastCheckValue,
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                }
              ),
              const SizedBox(height: 16),

              // ===== TABS =====
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: [
                    _TabButton(label: 'Condition', selected: _tabIndex == 0, onTap: () => setState(() => _tabIndex = 0)),
                    _TabButton(label: 'Schedule', selected: _tabIndex == 1, onTap: () => setState(() => _tabIndex = 1)),
                    _TabButton(label: 'Growth & Log', selected: _tabIndex == 2, onTap: () => setState(() => _tabIndex = 2)),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ===== TAB CONTENT =====
              if (_tabIndex == 0) _ConditionTab(plant: plant),
              if (_tabIndex == 1) _ScheduleTab(plantId: plant.id, plantName: plant.name),
              if (_tabIndex == 2) _GrowthTab(plantId: plant.id),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroCard(Plant plant) {
    Uint8List? bytes;
    if (plant.photoBase64 != null && plant.photoBase64!.isNotEmpty) {
      try { bytes = base64Decode(plant.photoBase64!); } catch (_) {}
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 200,
            child: Stack(
              children: [
                Positioned.fill(
                  child: bytes != null
                      ? Image.memory(bytes, fit: BoxFit.cover)
                      : Container(color: AppColors.primaryContainer, child: const Center(child: Icon(Icons.eco, size: 64, color: AppColors.primary))),
                ),
                Positioned(
                  top: 12, left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(999)),
                    child: Text(plant.category, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(plant.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('${plant.category} · ${plant.quantity} plants', style: const TextStyle(fontSize: 14, color: AppColors.onSurfaceVariant)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 16, runSpacing: 6,
                  children: [
                    _IconText(icon: Icons.calendar_today, text: 'Planted ${DateFormat('d MMM yyyy').format(plant.plantedAt)}'),
                    _IconText(icon: Icons.location_on, text: plant.location),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Plant _dummyEmpty() => Plant(
        id: '', userId: '', name: '', category: '', quantity: 0, location: '', notes: '',
        plantedAt: DateTime.now(), createdAt: DateTime.now(), updatedAt: DateTime.now(),
      );

  Future<void> _confirmDelete(BuildContext context, Plant plant) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Tanaman'),
        content: Text('Yakin ingin menghapus "${plant.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await context.read<PlantProvider>().deletePlant(plant.id);
      if (mounted) context.pop();
    }
  }
}

// ============================================================
// TAB 1 — CONDITION
// ============================================================
class _ConditionTab extends StatefulWidget {
  final Plant plant;
  const _ConditionTab({required this.plant});

  @override
  State<_ConditionTab> createState() => _ConditionTabState();
}

class _ConditionTabState extends State<_ConditionTab> {
  Future<void> _updateConditionManual() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.camera, imageQuality: 40, maxWidth: 600);
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    final noteCtrl = TextEditingController();
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Update Condition Manual', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(bytes, height: 150, fit: BoxFit.cover)),
              const SizedBox(height: 16),
              TextField(
                controller: noteCtrl, maxLines: 3,
                decoration: InputDecoration(hintText: 'Observation notes...', filled: true, fillColor: AppColors.surfaceContainerLow, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  final base64Img = base64Encode(bytes);
                  final ok = await context.read<PlantProvider>().updateCondition(widget.plant.id, base64Img, noteCtrl.text);
                  if (mounted) {
                    Navigator.pop(ctx);
                    if (ok) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Condition manual diperbarui')));
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, shape: StadiumBorder(), minimumSize: const Size(double.infinity, 48)),
                child: const Text('Save Condition'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<GrowthRecord>>(
      stream: context.read<PlantProvider>().repository.streamGrowths(widget.plant.id),
      builder: (context, snapshot) {
        GrowthRecord? latestGrowth;
        if (snapshot.hasData && snapshot.data!.isNotEmpty) {
          latestGrowth = snapshot.data!.first;
        }

        Uint8List? displayBytes;
        String displayNote = 'Belum ada catatan.';
        DateTime displayDate = widget.plant.updatedAt;
        bool isFromGrowth = false;

        if (latestGrowth != null) {
          try { displayBytes = base64Decode(latestGrowth.photoBase64); } catch (_) {}
          displayNote = latestGrowth.notes;
          displayDate = latestGrowth.recordedAt;
          isFromGrowth = true;
        } else if (widget.plant.conditionPhotoBase64 != null) {
          try { displayBytes = base64Decode(widget.plant.conditionPhotoBase64!); } catch (_) {}
          displayNote = widget.plant.conditionNote ?? 'Belum ada catatan.';
        }

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.outlineVariant)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Latest Plant Condition', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  TextButton.icon(
                    onPressed: _updateConditionManual,
                    icon: const Icon(Icons.add_a_photo, size: 16),
                    label: const Text('Update Manual'),
                  ),
                ],
              ),
              Row(
                children: [
                  Text(DateFormat('d MMM yyyy · HH:mm').format(displayDate), style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                  if (isFromGrowth) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: AppColors.primaryContainer, borderRadius: BorderRadius.circular(999)),
                      child: const Text('From Growth Log', style: TextStyle(fontSize: 10, color: AppColors.primary, fontWeight: FontWeight.w600)),
                    )
                  ]
                ],
              ),
              const SizedBox(height: 16),
              if (displayBytes != null)
                ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(displayBytes, height: 200, width: double.infinity, fit: BoxFit.cover))
              else
                Container(height: 150, width: double.infinity, decoration: BoxDecoration(color: AppColors.surfaceContainer, borderRadius: BorderRadius.circular(12)), child: const Center(child: Icon(Icons.image, size: 48, color: AppColors.onSurfaceVariant))),
              const SizedBox(height: 16),
              const Text('Observation Notes', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(displayNote, style: const TextStyle(fontSize: 14, height: 1.5)),
            ],
          ),
        );
      }
    );
  }
}

// ============================================================
// TAB 2 — SCHEDULE
// ============================================================
class _ScheduleTab extends StatelessWidget {
  final String plantId;
  final String plantName;
  const _ScheduleTab({required this.plantId, required this.plantName});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Care Schedule', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ElevatedButton.icon(
              onPressed: () => context.push('/plants/$plantId/add-schedule', extra: plantName),
              icon: const Icon(Icons.add, size: 16), label: const Text('Add Schedule'),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, shape: StadiumBorder()),
            )
          ],
        ),
        const SizedBox(height: 12),
        StreamBuilder<List<CareSchedule>>(
          stream: context.read<PlantProvider>().repository.streamSchedules(plantId),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final schedules = snapshot.data!;
            if (schedules.isEmpty) return const Text('Belum ada jadwal.', textAlign: TextAlign.center);

            return Column(
              children: schedules.map((s) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.outlineVariant)),
                child: Row(
                  children: [
                    Icon(s.activity == 'Watering' ? Icons.water_drop : s.activity == 'Fertilizing' ? Icons.eco : s.activity == 'Pruning' ? Icons.cut : Icons.visibility, color: AppColors.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.activity, style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text('${s.scheduleType} · ${s.reminderTime}', style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 20),
                      onPressed: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Hapus Jadwal'),
                            content: Text('Yakin ingin menghapus jadwal ${s.activity}?'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
                              ElevatedButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                                child: const Text('Hapus'),
                              ),
                            ],
                          ),
                        );
                        if (confirm == true && context.mounted) {
                          await context.read<PlantProvider>().deleteSchedule(plantId, s.id);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Jadwal dihapus')));
                          }
                        }
                      },
                    ),
                  ],
                ),
              )).toList(),
            );
          },
        ),
      ],
    );
  }
}

// ============================================================
// TAB 3 — GROWTH
// ============================================================
class _GrowthTab extends StatelessWidget {
  final String plantId;
  const _GrowthTab({required this.plantId});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Growth Tracking', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ElevatedButton.icon(
              onPressed: () => context.push('/plants/$plantId/add-growth'),
              icon: const Icon(Icons.add, size: 16), label: const Text('Add Record'),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryContainer, foregroundColor: AppColors.onPrimaryContainer, shape: StadiumBorder()),
            )
          ],
        ),
        const SizedBox(height: 12),
        StreamBuilder<List<GrowthRecord>>(
          stream: context.read<PlantProvider>().repository.streamGrowths(plantId),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final growths = snapshot.data!;
            if (growths.isEmpty) return const Text('Belum ada rekaman pertumbuhan.', textAlign: TextAlign.center);

            return Column(
              children: growths.map((g) {
                Uint8List? img;
                try { img = base64Decode(g.photoBase64); } catch (_) {}
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.outlineVariant)),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (img != null)
                        ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.memory(img, width: 60, height: 60, fit: BoxFit.cover))
                      else
                        Container(width: 60, height: 60, color: AppColors.surfaceContainer, child: const Icon(Icons.image)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(DateFormat('d MMM yyyy').format(g.recordedAt), style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                            const SizedBox(height: 4),
                            Text(g.notes, style: const TextStyle(fontSize: 14)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 20),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Hapus Rekaman'),
                              content: const Text('Yakin ingin menghapus rekaman pertumbuhan ini?'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                                  child: const Text('Hapus'),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true && context.mounted) {
                            await context.read<PlantProvider>().deleteGrowthRecord(plantId, g.id);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Rekaman dihapus')));
                            }
                          }
                        },
                      ),
                    ],
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}

// ============================================================
// WIDGET BANTU
// ============================================================
class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String value;

  const _StatCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.onSurface),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IconText extends StatelessWidget {
  final IconData icon;
  final String text;
  const _IconText({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
      ],
    );
  }
}

class _TabButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TabButton({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            boxShadow: selected ? [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2))] : null,
          ),
          child: Text(
            label, textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: selected ? AppColors.primary : AppColors.onSurfaceVariant, letterSpacing: 0.2),
          ),
        ),
      ),
    );
  }
}