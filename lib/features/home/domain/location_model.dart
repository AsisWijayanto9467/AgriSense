enum LocationStatus {
  unknown,
  loading,
  ready,
  serviceDisabled, // GPS/lokasi perangkat mati
  denied, // izin ditolak (masih bisa diminta lagi)
  deniedForever, // izin ditolak permanen, harus lewat pengaturan
  error, // gagal mendapat posisi
}

class UserLocation {
  final double latitude;
  final double longitude;
  final String label;

  const UserLocation({
    required this.latitude,
    required this.longitude,
    required this.label,
  });
}

class LocationResult {
  final LocationStatus status;
  final UserLocation? location;

  const LocationResult(this.status, [this.location]);
}