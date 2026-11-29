import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/plant_species_repository.dart';
import '../../domain/plant_species.dart';

class ExplorePlantsScreen extends StatefulWidget {
  const ExplorePlantsScreen({super.key});

  @override
  State<ExplorePlantsScreen> createState() => _ExplorePlantsScreenState();
}

class _ExplorePlantsScreenState extends State<ExplorePlantsScreen> {
  final _searchCtrl = TextEditingController();
  final _repository = PlantSpeciesRepository();
  final ScrollController _scrollController = ScrollController();

  List<PlantSpecies> _plants = [];
  bool _isLoading = true;
  String _error = '';

  // Variabel untuk Pagination
  int _page = 1;
  bool _isLoadMore = false;
  bool _hasMore = true;
  String _currentQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchPlants();

    // Listener deteksi scroll mentok bawah
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 200) {
        _loadMorePlants();
      }
    });
  }

  Future<void> _fetchPlants([String query = '']) async {
    setState(() {
      _isLoading = true;
      _error = '';
      _page = 1; // Reset ke halaman 1
      _hasMore = true;
      _currentQuery = query;
    });

    try {
      final results = await _repository.fetchSpeciesList(
        query: query,
        page: _page,
      );
      if (!mounted) return;
      setState(() {
        _plants = results;
        _isLoading = false;
        // Perenual API biasanya mengembalikan 30 data per halaman. Jika kurang, berarti habis.
        _hasMore = results.length >= 30;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  // Fungsi untuk meload data selanjutnya
  Future<void> _loadMorePlants() async {
    // Jangan load jika sedang loading, data habis, atau sedang error
    if (_isLoadMore || !_hasMore || _isLoading || _error.isNotEmpty) return;

    setState(() {
      _isLoadMore = true;
    });

    try {
      final nextPage = _page + 1;
      final results = await _repository.fetchSpeciesList(
        query: _currentQuery,
        page: nextPage,
      );

      if (!mounted) return;

      setState(() {
        _page = nextPage;
        _plants.addAll(results);
        _isLoadMore = false;
        _hasMore = results.length >= 30;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadMore = false;
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal memuat data baru: $e')));
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollController.dispose();
    super.dispose();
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
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Explore Plants',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            Text(
              'Discover plants and learn how to grow them',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.onSurfaceVariant,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // ===== SEARCH BAR =====
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _searchCtrl,
                onSubmitted: (v) => _fetchPlants(v),
                decoration: InputDecoration(
                  hintText: 'Search plants...',
                  hintStyle: const TextStyle(
                    fontSize: 14,
                    color: AppColors.onSurfaceVariant,
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    size: 20,
                    color: AppColors.onSurfaceVariant,
                  ),
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(color: AppColors.outline),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(color: AppColors.outline),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),

            // ===== LIST CONTENT =====
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    )
                  : _error.isNotEmpty
                      ? Center(
                          child: Text(
                            _error,
                            style: const TextStyle(color: AppColors.error),
                          ),
                        )
                      : _plants.isEmpty
                          ? const Center(child: Text('Tanaman tidak ditemukan.'))
                          // ⭐ PERUBAHAN UTAMA DI SINI: CustomScrollView
                          : CustomScrollView(
                              controller: _scrollController,
                              slivers: [
                                // 1. Grid Tanaman
                                SliverPadding(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 0, 16, 0),
                                  sliver: SliverGrid(
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 2,
                                      mainAxisExtent: 216,
                                      crossAxisSpacing: 12,
                                      mainAxisSpacing: 12,
                                    ),
                                    delegate: SliverChildBuilderDelegate(
                                      (context, index) {
                                        final plant = _plants[index];
                                        return _SpeciesCard(
                                          plant: plant,
                                          onTap: () => context.push(
                                              '/plants/explore/${plant.id}'),
                                        );
                                      },
                                      childCount: _plants.length,
                                    ),
                                  ),
                                ),

                                // 2. Indikator Loading di Tengah Layar
                                if (_isLoadMore)
                                  const SliverToBoxAdapter(
                                    child: Padding(
                                      padding:
                                          EdgeInsets.symmetric(vertical: 24),
                                      child: Center(
                                        child: CircularProgressIndicator(
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                  ),

                                // 3. Spacing bawah
                                const SliverToBoxAdapter(
                                  child: SizedBox(height: 16),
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

// ===== CARD UNTUK GRID (Tidak Ada Perubahan) =====
class _SpeciesCard extends StatelessWidget {
  final PlantSpecies plant;
  final VoidCallback onTap;

  const _SpeciesCard({required this.plant, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.outlineVariant),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF075E42).withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Gambar
            SizedBox(
              height: 100,
              width: double.infinity,
              child: plant.imageUrl != null
                  ? Image.network(
                      plant.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          Container(color: AppColors.surfaceContainer),
                    )
                  : Container(
                      color: AppColors.surfaceContainer,
                      child: const Center(
                        child: Icon(Icons.eco, color: AppColors.primary),
                      ),
                    ),
            ),

            // Konten (Badge, Nama, Ilmiah, dan Tombol)
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Badge Type
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      (plant.type ?? 'Plant').toUpperCase(),
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),

                  // Nama Umum
                  Text(
                    plant.commonName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onSurface,
                    ),
                  ),

                  // Nama Ilmiah
                  Text(
                    plant.scientificName.isNotEmpty
                        ? plant.scientificName.first
                        : '-',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      fontStyle: FontStyle.italic,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Tombol View Details
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'View Details',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onPrimaryContainer,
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