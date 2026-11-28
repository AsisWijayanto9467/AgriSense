import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../data/plant_species_repository.dart';
import '../../domain/plant_species.dart';

class SpeciesDetailScreen extends StatefulWidget {
  final int speciesId;
  const SpeciesDetailScreen({super.key, required this.speciesId});

  @override
  State<SpeciesDetailScreen> createState() => _SpeciesDetailScreenState();
}

class _SpeciesDetailScreenState extends State<SpeciesDetailScreen> {
  final _repository = PlantSpeciesRepository();
  PlantSpecies? _plant;
  bool _isLoading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _fetchDetail();
  }

  Future<void> _fetchDetail() async {
    try {
      final result = await _repository.fetchSpeciesDetail(widget.speciesId);
      setState(() {
        _plant = result;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
          onPressed: () => context.pop(),
        ),
        title: const Text('Plant Details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _error.isNotEmpty
              ? Center(child: Text(_error, style: const TextStyle(color: AppColors.error)))
              : _buildContent(),
    );
  }

  Widget _buildContent() {
    final plant = _plant!;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ===== HERO IMAGE =====
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                height: 250,
                color: AppColors.surfaceContainer,
                child: plant.imageUrl != null
                    ? Image.network(plant.imageUrl!, fit: BoxFit.cover)
                    : const Center(child: Icon(Icons.eco, size: 64, color: AppColors.primary)),
              ),
            ),
            const SizedBox(height: 16),

            // ===== TITLE =====
            Text(plant.commonName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.onSurface)),
            Text(plant.scientificName.isNotEmpty ? plant.scientificName.first : '-', style: const TextStyle(fontSize: 14, fontStyle: FontStyle.italic, color: AppColors.onSurfaceVariant)),
            const SizedBox(height: 16),

            // ===== BADGES =====
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (plant.type != null) _badge(Icons.category, plant.type!),
                if (plant.cycle != null) _badge(Icons.sync, plant.cycle!),
                if (plant.careLevel != null) _badge(Icons.star, 'Care: ${plant.careLevel!}'),
                if (plant.watering != null) _badge(Icons.water_drop, plant.watering!),
              ],
            ),
            const SizedBox(height: 24),

            // ===== DESCRIPTION =====
            const Text('Description', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(plant.description ?? 'Tidak ada deskripsi tersedia.', style: const TextStyle(fontSize: 14, color: AppColors.onSurfaceVariant, height: 1.6)),
            const SizedBox(height: 24),

            // ===== TRAITS =====
            const Text('Traits', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            _traitRow('Drought Tolerant', plant.droughtTolerant),
            _traitRow('Thorny', plant.thorny),
            _traitRow('Indoor', plant.indoor),
            _traitRow('Tropical', plant.tropical),
            _traitRow('Poisonous to Humans', plant.poisonousToHumans),
            _traitRow('Poisonous to Pets', plant.poisonousToPets),
          ],
        ),
      ),
    );
  }

  Widget _badge(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: AppColors.primaryContainer, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.primary),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
        ],
      ),
    );
  }

  Widget _traitRow(String label, bool? value) {
    if (value == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14, color: AppColors.onSurfaceVariant)),
          Icon(value ? Icons.check_circle : Icons.cancel, size: 20, color: value ? AppColors.healthy : AppColors.error),
        ],
      ),
    );
  }
}