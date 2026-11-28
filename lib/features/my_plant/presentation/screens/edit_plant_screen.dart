import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../domain/plant.dart'; // Pastikan import ini ada
import '../providers/plant_provider.dart';

class EditPlantScreen extends StatefulWidget {
  final String plantId;
  const EditPlantScreen({super.key, required this.plantId});

  @override
  State<EditPlantScreen> createState() => _EditPlantScreenState();
}

class _EditPlantScreenState extends State<EditPlantScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _locationCtrl;
  late TextEditingController _notesCtrl;
  late TextEditingController _quantityCtrl;

  String _category = 'Vegetable';
  String _healthStatus = 'Healthy';
  Uint8List? _photoBytes;
  bool _submitting = false;
  bool _initialized = false;

  static const _categories = [
    'Vegetable', 'Fruit', 'Flower', 'Herb', 'Indoor', 'Other',
  ];

  static const _healthStatuses = [
    'Healthy', 'Needs Attention', 'Diseased', 'Critical',
  ];

  // Fungsi inisialisasi form dipanggil setelah tanaman ditemukan
  void _initForm(Plant plant) {
    if (_initialized) return;
    _nameCtrl = TextEditingController(text: plant.name);
    _locationCtrl = TextEditingController(text: plant.location);
    _notesCtrl = TextEditingController(text: plant.notes);
    _quantityCtrl = TextEditingController(text: plant.quantity.toString());
    _category = plant.category;
    _healthStatus = plant.healthStatus;

    if (plant.photoBase64 != null && plant.photoBase64!.isNotEmpty) {
      try { _photoBytes = base64Decode(plant.photoBase64!); } catch (_) {}
    }
    _initialized = true;
  }

  @override
  void dispose() {
    // Tambahkan pengecekan agar tidak error jika dispose dipanggil sebelum inisialisasi
    if (_initialized) {
      _nameCtrl.dispose();
      _locationCtrl.dispose();
      _notesCtrl.dispose();
      _quantityCtrl.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 50,
      maxWidth: 512,
      maxHeight: 512,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (bytes.length > 700 * 1024) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto terlalu besar.'), backgroundColor: AppColors.error),
      );
      return;
    }
    setState(() => _photoBytes = bytes);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);
    final provider = context.read<PlantProvider>();
    
    // Ambil data asli untuk createdAt & plantedAt
    final originalPlant = provider.plants.firstWhere((p) => p.id == widget.plantId);

    final updatedPlant = Plant(
      id: originalPlant.id,
      userId: originalPlant.userId,
      name: _nameCtrl.text.trim(),
      category: _category,
      quantity: int.tryParse(_quantityCtrl.text.trim()) ?? 1,
      location: _locationCtrl.text.trim(),
      notes: _notesCtrl.text.trim(),
      photoBase64: _photoBytes != null ? base64Encode(_photoBytes!) : null,
      healthStatus: _healthStatus,
      conditionPhotoBase64: originalPlant.conditionPhotoBase64,
      conditionNote: originalPlant.conditionNote,
      plantedAt: originalPlant.plantedAt,
      createdAt: originalPlant.createdAt,
      updatedAt: DateTime.now(),
    );

    final ok = await provider.updatePlant(updatedPlant);

    if (!mounted) return;
    setState(() => _submitting = false);

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tanaman berhasil diperbarui'), backgroundColor: AppColors.success),
      );
      context.pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage ?? 'Gagal update tanaman'), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // ⭐ GUNAKAN CONSUMER AGAR MENUNGGU DATA TANAMAN SIAP
    return Consumer<PlantProvider>(
      builder: (context, provider, child) {
        // Cari tanaman dengan aman (tanpa melempar error)
        Plant? plant;
        try {
          plant = provider.plants.firstWhere((p) => p.id == widget.plantId);
        } catch (_) {
          plant = null;
        }

        // Jika data belum siap, tampilkan loading
        if (plant == null || provider.isLoading) {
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
            body: const Center(child: CircularProgressIndicator(color: AppColors.primary)),
          );
        }

        // Inisialisasi form setelah tanaman ditemukan
        _initForm(plant);

        // Tampilkan form
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.background,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
              onPressed: () => context.pop(),
            ),
            title: const Text(
              'Edit Plant',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.onSurface),
            ),
            centerTitle: true,
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GestureDetector(
                      onTap: _submitting ? null : _pickPhoto,
                      child: Container(
                        height: 200,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.outlineVariant),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _photoBytes != null
                            ? Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.memory(_photoBytes!, fit: BoxFit.cover),
                                  Positioned(
                                    top: 8, right: 8,
                                    child: Container(
                                      decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                                      child: IconButton(
                                        icon: const Icon(Icons.close, color: Colors.white, size: 18),
                                        onPressed: () => setState(() => _photoBytes = null),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 56, height: 56,
                                    decoration: const BoxDecoration(color: AppColors.primaryContainer, shape: BoxShape.circle),
                                    child: const Icon(Icons.add_a_photo, size: 26, color: AppColors.primary),
                                  ),
                                  const SizedBox(height: 12),
                                  const Text('Tap to change plant photo', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.onSurface)),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    _FieldLabel('Plant Name'),
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: _inputDecoration('e.g. Cabai Rawit'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama tanaman wajib diisi' : null,
                    ),
                    const SizedBox(height: 16),

                    _FieldLabel('Category'),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.outline)),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _category,
                          isExpanded: true,
                          items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                          onChanged: (v) => setState(() => _category = v ?? 'Other'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    _FieldLabel('Health Status'),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.outline)),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _healthStatus,
                          isExpanded: true,
                          items: _healthStatuses.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                          onChanged: (v) => setState(() => _healthStatus = v ?? 'Healthy'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    _FieldLabel('Quantity'),
                    TextFormField(
                      controller: _quantityCtrl,
                      keyboardType: TextInputType.number,
                      decoration: _inputDecoration('e.g. 6'),
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '');
                        if (n == null || n < 1) return 'Jumlah minimal 1';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    _FieldLabel('Location'),
                    TextFormField(
                      controller: _locationCtrl,
                      decoration: _inputDecoration('e.g. Backyard Bed A'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Lokasi tanam wajib diisi' : null,
                    ),
                    const SizedBox(height: 16),

                    _FieldLabel('Notes (optional)'),
                    TextFormField(
                      controller: _notesCtrl,
                      maxLines: 4,
                      decoration: _inputDecoration('e.g. Ditanam dari bibit...'),
                    ),
                    const SizedBox(height: 28),

                    SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _submitting ? null : _submit,
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, shape: const StadiumBorder()),
                        child: _submitting
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : const Text('Save Changes', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  InputDecoration _inputDecoration(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 14, color: AppColors.onSurfaceVariant),
        filled: true,
        fillColor: AppColors.surfaceContainerLow,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.outline)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.outline)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.error)),
      );
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.onSurface, letterSpacing: 0.2),
      ),
    );
  }
}