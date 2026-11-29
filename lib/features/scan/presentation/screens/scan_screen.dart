import 'dart:convert';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../providers/scan_provider.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with WidgetsBindingObserver {
  final _picker = ImagePicker();
  String _mode = 'disease'; // 'disease' atau 'identify'
  Uint8List? _selectedImage;

  // Kamera
  CameraController? _camera;
  bool _cameraReady = false;
  bool _isCapturing = false;
  bool _flashOn = false;
  String? _cameraError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ScanProvider>().startListening();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera?.dispose();
    super.dispose();
  }

  // Lepas kamera saat app di-background, nyalakan lagi saat kembali
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _camera;
    if (controller == null || !controller.value.isInitialized) return;

    if (state == AppLifecycleState.inactive) {
      setState(() {
        _camera = null;
        _cameraReady = false;
        _flashOn = false;
      });
      controller.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (!mounted) return;
        setState(() => _cameraError = 'Kamera tidak ditemukan');
        return;
      }

      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        back,
        ResolutionPreset.medium, // medium agar ukuran file aman untuk Firestore
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      await controller.initialize();
      await controller.setFlashMode(FlashMode.off);

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _camera = controller;
        _cameraReady = true;
        _cameraError = null;
        _flashOn = false;
      });
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() {
        _cameraReady = false;
        _cameraError = e.code == 'CameraAccessDenied'
            ? 'Izin kamera ditolak. Aktifkan di pengaturan.'
            : 'Kamera gagal dibuka: ${e.description ?? e.code}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _cameraReady = false;
        _cameraError = 'Kamera gagal dibuka: $e';
      });
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleFlash() async {
    final controller = _camera;
    if (controller == null || !_cameraReady) {
      _showSnack('Kamera belum siap');
      return;
    }

    try {
      final next = !_flashOn;
      // torch = lampu menyala terus, jadi terlihat di preview dan ikut saat foto
      await controller.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      if (!mounted) return;
      setState(() => _flashOn = next);
    } on CameraException {
      if (!mounted) return;
      _showSnack('Flash tidak tersedia di perangkat ini');
    }
  }

  Future<void> _capture() async {
    final controller = _camera;

    // Fallback: kalau kamera live tidak tersedia, pakai kamera bawaan sistem
    if (controller == null || !_cameraReady) {
      await _pickImage(ImageSource.camera);
      return;
    }
    if (_isCapturing || controller.value.isTakingPicture) return;

    setState(() => _isCapturing = true);
    try {
      final file = await controller.takePicture();
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      _setImage(bytes);
    } on CameraException catch (e) {
      if (!mounted) return;
      _showSnack('Gagal mengambil gambar: ${e.description ?? e.code}');
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  void _setImage(Uint8List bytes) {
    if (bytes.length > 900 * 1024) {
      _showSnack('Gambar terlalu besar. Pilih gambar lain.');
      return;
    }
    setState(() => _selectedImage = bytes);
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 60,
        maxWidth: 1024,
      );
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        if (!mounted) return;
        _setImage(bytes);
      }
    } catch (e) {
      if (!mounted) return;
      _showSnack('Gagal mengambil gambar: $e');
    }
  }

  Future<void> _analyze() async {
    if (_selectedImage == null) {
      _showSnack('Silakan ambil atau pilih foto terlebih dahulu');
      return;
    }

    final provider = context.read<ScanProvider>();
    final result = await provider.analyze(
      mode: _mode,
      base64Image: base64Encode(_selectedImage!),
    );

    if (!mounted) return;
    if (result != null) {
      context.push('/scan/result', extra: result);
    } else if (provider.notPlant) {
      await _showNotPlantDialog(provider.detectedObject);
    } else {
      _showSnack(provider.errorMessage ?? 'Gagal menganalisis');
    }
  }

  Future<void> _showNotPlantDialog(String? detected) async {
    final hasDetected = detected != null && detected.trim().isNotEmpty;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(
          Icons.warning_amber_rounded,
          color: AppColors.warning,
          size: 40,
        ),
        title: const Text(
          'Bukan tanaman atau buah',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        content: Text(
          hasDetected
              ? 'Objek pada foto terdeteksi sebagai "$detected", bukan tanaman, buah, atau pohon.\n\nSilakan kirim ulang gambar yang menampilkan tanaman.'
              : 'Objek pada foto bukan tanaman, buah, atau pohon.\n\nSilakan kirim ulang gambar yang menampilkan tanaman.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, height: 1.5),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              elevation: 0,
              shape: const StadiumBorder(),
            ),
            child: const Text('Kirim Ulang Gambar'),
          ),
        ],
      ),
    );

    // Kosongkan foto agar kamera live tampil lagi dan user bisa foto ulang
    if (!mounted) return;
    setState(() => _selectedImage = null);
  }

  // ===== Isi frame preview =====
  Widget _buildPreviewContent() {
    if (_selectedImage != null) {
      return Image.memory(_selectedImage!, fit: BoxFit.cover);
    }

    final controller = _camera;
    if (_cameraReady && controller != null && controller.value.isInitialized) {
      final size = controller.value.previewSize!;
      return ClipRect(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            // previewSize berorientasi landscape, tukar untuk mode portrait
            width: size.height,
            height: size.width,
            child: CameraPreview(controller),
          ),
        ),
      );
    }

    return Container(
      color: AppColors.onSurface,
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.image_outlined, size: 64, color: Colors.white54),
            const SizedBox(height: 12),
            Text(
              _cameraError ?? 'Menyiapkan kamera...',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAnalyzing = context.watch<ScanProvider>().isAnalyzing;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ===== HEADER =====
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AI Plant Scanner',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppColors.onSurface,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Detect leaf diseases or identify plant species',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: () => context.push('/scan/history'),
                    icon: const Icon(Icons.history, size: 16),
                    label: const Text(
                      'Last Result',
                      style: TextStyle(fontSize: 11),
                    ),
                    style: TextButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.onSurface,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                        side: const BorderSide(color: AppColors.outline),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ===== MODE SWITCHER =====
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: [
                    _ModeButton(
                      label: 'Disease Detection',
                      selected: _mode == 'disease',
                      onTap: () => setState(() => _mode = 'disease'),
                    ),
                    _ModeButton(
                      label: 'Plant Identification',
                      selected: _mode == 'identify',
                      onTap: () => setState(() => _mode = 'identify'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ===== CAMERA PREVIEW =====
              Container(
                height: 320,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  color: AppColors.onSurface,
                  border: Border.all(color: AppColors.outline),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF075E42).withOpacity(0.12),
                      blurRadius: 24,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    // Kamera live / foto terpilih
                    Positioned.fill(child: _buildPreviewContent()),

                    // Viewfinder corners
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Stack(
                            children: [
                              _corner(Alignment.topLeft, false, false),
                              _corner(Alignment.topRight, false, true),
                              _corner(Alignment.bottomLeft, true, false),
                              _corner(Alignment.bottomRight, true, true),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Instruksi
                    Positioned(
                      top: 12,
                      left: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.6),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          _mode == 'disease'
                              ? 'Arahkan daun atau bagian tanaman yang sakit ke tengah frame'
                              : 'Arahkan seluruh tanaman atau rumpun daun yang jelas',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),

                    // Tombol ulangi (muncul kalau sudah ada foto)
                    if (_selectedImage != null)
                      Positioned(
                        bottom: 12,
                        right: 12,
                        child: Material(
                          color: Colors.black.withOpacity(0.6),
                          shape: const StadiumBorder(),
                          child: InkWell(
                            customBorder: const StadiumBorder(),
                            onTap: () => setState(() => _selectedImage = null),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.refresh,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Ulangi',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ===== CAPTURE CONTROLS =====
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.outlineVariant),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _actionButton(
                          icon: Icons.photo_library_outlined,
                          label: 'Gallery',
                          onTap: () => _pickImage(ImageSource.gallery),
                        ),
                        GestureDetector(
                          onTap: _capture,
                          child: Container(
                            width: 68,
                            height: 68,
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withOpacity(0.2),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Container(
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                              child: _isCapturing
                                  ? const Padding(
                                      padding: EdgeInsets.all(18),
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.photo_camera,
                                      color: Colors.white,
                                      size: 28,
                                    ),
                            ),
                          ),
                        ),
                        _actionButton(
                          icon: _flashOn ? Icons.flash_on : Icons.flash_off,
                          label: _flashOn ? 'Flash On' : 'Flash Off',
                          active: _flashOn,
                          onTap: _toggleFlash,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: isAnalyzing ? null : _analyze,
                        icon: isAnalyzing
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.biotech, size: 20),
                        label: Text(
                          isAnalyzing
                              ? 'Menganalisis...'
                              : (_mode == 'disease'
                                    ? 'Analyze Plant'
                                    : 'Identify Plant'),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.onPrimary,
                          elevation: 0,
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ===== TIPS =====
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.lightbulb_outline,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Tips for accurate AI results',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onPrimaryContainer,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Gunakan cahaya alami, hindari bayangan keras, dan pegang ponsel 15–20 cm dari daun.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _corner(Alignment alignment, bool isBottom, bool isRight) {
    return Align(
      alignment: alignment,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          border: Border(
            top: isBottom
                ? BorderSide.none
                : const BorderSide(color: AppColors.primaryContainer, width: 4),
            bottom: isBottom
                ? const BorderSide(color: AppColors.primaryContainer, width: 4)
                : BorderSide.none,
            left: isRight
                ? BorderSide.none
                : const BorderSide(color: AppColors.primaryContainer, width: 4),
            right: isRight
                ? const BorderSide(color: AppColors.primaryContainer, width: 4)
                : BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool active = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: active
                  ? AppColors.primaryContainer
                  : AppColors.surfaceContainer,
              shape: BoxShape.circle,
              border: active
                  ? Border.all(color: AppColors.primary, width: 1.5)
                  : null,
            ),
            child: Icon(
              icon,
              color: active ? AppColors.primary : AppColors.onSurfaceVariant,
              size: 22,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: active ? AppColors.primary : AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModeButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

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
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected
                  ? AppColors.onPrimary
                  : AppColors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
