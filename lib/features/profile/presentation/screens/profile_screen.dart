import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/notification_helper.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../my_plant/presentation/providers/plant_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with WidgetsBindingObserver {
  bool _uploading = false;

  // ⭐ Status notifikasi
  bool _notifOn = false; // izin sistem && switch app
  bool _alarmOn = true;
  bool _notifBusy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadNotifState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Kembali dari Pengaturan HP: baca ulang status izin
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _loadNotifState();
  }

  Future<void> _loadNotifState() async {
    final system = await NotificationHelper.areEnabled();
    final appPref = await NotificationHelper.getNotificationsPref();
    final alarm = await NotificationHelper.getAlarmPref();
    if (!mounted) return;
    setState(() {
      _notifOn = system && appPref;
      _alarmOn = alarm;
    });
  }

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? AppColors.error : null,
      ),
    );
  }

  Future<void> _toggleNotifications(bool value) async {
    if (_notifBusy) return;
    setState(() => _notifBusy = true);
    try {
      if (value) {
        var granted = await NotificationHelper.areEnabled();
        if (!granted) granted = await NotificationHelper.requestPermissions();
        if (!granted) {
          _snack('Izin notifikasi ditolak. Aktifkan lewat Pengaturan HP.',
              error: true);
          return;
        }
        await NotificationHelper.setNotificationsPref(true);
        if (!mounted) return;
        setState(() => _notifOn = true);
        await context.read<PlantProvider>().rescheduleAllNotifications();
        _snack('Notifikasi diaktifkan');
      } else {
        await NotificationHelper.setNotificationsPref(false);
        await NotificationHelper.cancelAll();
        if (!mounted) return;
        setState(() => _notifOn = false);
        _snack('Notifikasi dimatikan');
      }
    } finally {
      if (mounted) setState(() => _notifBusy = false);
    }
  }

  Future<void> _toggleAlarm(bool value) async {
    if (_notifBusy) return;
    setState(() => _notifBusy = true);
    try {
      await NotificationHelper.setAlarmPref(value);
      if (!mounted) return;
      setState(() => _alarmOn = value);
      if (value) {
        await context.read<PlantProvider>().rescheduleAllNotifications();
        _snack('Alarm perawatan diaktifkan');
      } else {
        await NotificationHelper.cancelAll();
        _snack('Alarm perawatan dimatikan');
      }
    } finally {
      if (mounted) setState(() => _notifBusy = false);
    }
  }

  // ⭐ Upload foto via Base64 (tanpa Storage)
  Future<void> _pickAndUploadPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 50,
      maxWidth: 512,
      maxHeight: 512,
    );
    if (picked == null) return;

    setState(() => _uploading = true);
    try {
      final bytes = await picked.readAsBytes();

      if (bytes.length > 700 * 1024) {
        _snack('Foto terlalu besar. Pilih foto lain.', error: true);
        return;
      }

      final auth = context.read<AuthProvider>();
      final ok = await auth.updatePhoto(bytes);
      _snack(ok ? 'Foto profil diperbarui' : 'Gagal upload', error: !ok);
    } catch (e) {
      debugPrint('❌ pickAndUploadPhoto: $e');
      _snack('Gagal: $e', error: true);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _editName() async {
    final auth = context.read<AuthProvider>();
    final ctrl = TextEditingController(text: auth.user?.displayName ?? '');
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Nama'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'Nama Lengkap'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final ok = await auth.updateDisplayName(ctrl.text.trim());
              _snack(ok ? 'Nama diperbarui' : 'Gagal update', error: !ok);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Yakin ingin keluar dari AgriSense?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onPrimary,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await context.read<AuthProvider>().logout();
    }
  }

  Uint8List? _getPhotoBytes(String? photoBase64) {
    if (photoBase64 == null || photoBase64.isEmpty) return null;
    try {
      return base64Decode(photoBase64);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final displayName = user?.displayName ?? 'Pengguna';
    final email = user?.email ?? '-';
    final photoBytes = _getPhotoBytes(user?.photoBase64);
    final initial = displayName.trim().isNotEmpty
        ? displayName.trim()[0].toUpperCase()
        : 'A';

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Profile',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
                letterSpacing: -0.25,
              ),
            ),
            const SizedBox(height: 16),

            // ===== USER CARD =====
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.outlineVariant),
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: _uploading ? null : _pickAndUploadPhoto,
                    child: Stack(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: AppColors.primaryContainer, width: 2),
                            color: AppColors.primaryContainer,
                          ),
                          child: ClipOval(
                            child: _uploading
                                ? const Center(
                                    child: SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  )
                                : photoBytes != null
                                    ? Image.memory(
                                        photoBytes,
                                        fit: BoxFit.cover,
                                        gaplessPlayback: true,
                                      )
                                    : Center(
                                        child: Text(
                                          initial,
                                          style: const TextStyle(
                                            fontSize: 26,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: AppColors.surface, width: 2),
                            ),
                            child: const Icon(Icons.camera_alt,
                                size: 11, color: AppColors.onPrimary),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: AppColors.onSurface,
                            height: 1.2,
                          ),
                        ),
                        Text(
                          email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.onSurfaceVariant,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 6), // ⭐ sebelumnya 8 + padding tap target
                        OutlinedButton.icon(
                          onPressed: _editName,
                          icon: const Icon(Icons.edit, size: 14),
                          label: const Text('Edit Profile',
                              style: TextStyle(fontSize: 11)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.onPrimaryContainer,
                            backgroundColor: AppColors.primaryContainer,
                            side: BorderSide.none,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 4),
                            minimumSize: const Size(0, 28),
                            // ⭐ hilangkan area sentuh 48px yang membuat jarak terlihat besar
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            visualDensity: VisualDensity.compact,
                            shape: const StadiumBorder(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ===== NOTIFICATION =====
            const _SectionLabel('Notification Preferences'),
            const SizedBox(height: 8),
            _SectionCard(
              children: [
                _SwitchTile(
                  icon: Icons.notifications_outlined,
                  title: 'Notifications',
                  subtitle: 'Izinkan AgriSense menampilkan notifikasi',
                  value: _notifOn,
                  onChanged: _notifBusy ? null : _toggleNotifications,
                ),
                const Divider(height: 1, color: AppColors.outlineVariant),
                _SwitchTile(
                  icon: Icons.alarm,
                  title: 'Care Reminder Alarms',
                  subtitle: _notifOn
                      ? 'Alarm menyiram, memupuk, dan perawatan lainnya'
                      : 'Aktifkan Notifications terlebih dahulu',
                  value: _notifOn && _alarmOn,
                  onChanged:
                      (_notifOn && !_notifBusy) ? _toggleAlarm : null,
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ===== APP & SUPPORT =====
            const _SectionLabel('App & Support'),
            const SizedBox(height: 8),
            _SectionCard(
              children: [
                _SettingTile(
                  icon: Icons.language,
                  title: 'Language',
                  trailing: 'English',
                  onTap: () {},
                ),
                const Divider(height: 1, color: AppColors.outlineVariant),
                _SettingTile(
                  icon: Icons.palette_outlined,
                  title: 'Theme',
                  trailing: 'Light',
                  onTap: () {},
                ),
                const Divider(height: 1, color: AppColors.outlineVariant),
                _SettingTile(
                  icon: Icons.shield_outlined,
                  title: 'Privacy and Security',
                  onTap: () {},
                ),
                const Divider(height: 1, color: AppColors.outlineVariant),
                _SettingTile(
                  icon: Icons.help_outline,
                  title: 'Help and Support',
                  onTap: () {},
                ),
                const Divider(height: 1, color: AppColors.outlineVariant),
                _SettingTile(
                  icon: Icons.info_outline,
                  title: 'About AgriSense',
                  trailing: 'v2.4.0',
                  onTap: () {},
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ===== LOGOUT =====
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _logout,
                icon: const Icon(Icons.logout, size: 20),
                label: const Text(
                  'Log Out',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.1,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.errorContainer,
                  foregroundColor: AppColors.onErrorContainer,
                  elevation: 0,
                  shape: const StadiumBorder(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// WIDGET BANTU
// ============================================================
class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.onSurfaceVariant,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final List<Widget> children;
  const _SectionCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(children: children),
    );
  }
}

class _SettingTile extends StatelessWidget {
  final IconData icon;
  final Color? iconBg;
  final Color? iconColor;
  final String title;
  final String? subtitle;
  final String? trailing;
  final VoidCallback onTap;

  const _SettingTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.iconBg,
    this.iconColor,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            if (iconBg != null)
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: iconColor),
              )
            else
              Icon(icon, size: 20, color: AppColors.onSurfaceVariant),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurface,
                      letterSpacing: 0.2,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            if (trailing != null)
              Text(
                trailing!,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right,
                size: 18, color: AppColors.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged; // null = nonaktif

  const _SwitchTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                    letterSpacing: 0.2,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppColors.primary,
          ),
        ],
      ),
    );
  }
}