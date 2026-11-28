import 'package:firebase_auth/firebase_auth.dart';

class AppUser {
  final String uid;
  final String? email;
  final String? displayName;
  final String? photoUrl;
  final String? photoBase64; // ⭐ BARU

  const AppUser({
    required this.uid,
    this.email,
    this.displayName,
    this.photoUrl,
    this.photoBase64,
  });

  factory AppUser.fromFirebaseUser(User user) => AppUser(
        uid: user.uid,
        email: user.email,
        displayName: user.displayName,
        photoUrl: user.photoURL,
      );

  AppUser copyWith({
    String? displayName,
    String? photoUrl,
    String? photoBase64,
  }) =>
      AppUser(
        uid: uid,
        email: email,
        displayName: displayName ?? this.displayName,
        photoUrl: photoUrl ?? this.photoUrl,
        photoBase64: photoBase64 ?? this.photoBase64,
      );

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'email': email,
        'displayName': displayName,
        'photoUrl': photoUrl,
        'photoBase64': photoBase64,
      };
}