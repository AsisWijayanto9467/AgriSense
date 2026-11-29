import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../my_plant/domain/care_schedule.dart';
import '../../my_plant/domain/plant.dart';
import '../../scan/domain/scan_result.dart';

class HomeRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  HomeRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  // Sama dengan PlantRepository: users/{uid}/plants
  CollectionReference<Map<String, dynamic>>? get _plantsRef {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    return _firestore.collection('users').doc(uid).collection('plants');
  }

  Stream<List<Plant>> streamPlants() {
    final ref = _plantsRef;
    if (ref == null) return Stream.value(const <Plant>[]);

    return ref.orderBy('createdAt', descending: true).snapshots().map((snap) {
      final plants = <Plant>[];
      for (final d in snap.docs) {
        try {
          plants.add(Plant.fromMap(d.id, d.data()));
        } catch (e) {
          debugPrint('⚠️ Plant ${d.id} dilewati: $e');
        }
      }
      return plants;
    });
  }

  // Sama dengan PlantRepository: users/{uid}/plants/{plantId}/schedules
  Stream<List<CareSchedule>> streamSchedules(String plantId) {
    final ref = _plantsRef;
    if (ref == null) return Stream.value(const <CareSchedule>[]);

    return ref.doc(plantId).collection('schedules').snapshots().map((snap) {
      final list = <CareSchedule>[];
      for (final d in snap.docs) {
        try {
          list.add(CareSchedule.fromMap(d.id, d.data()));
        } catch (e) {
          debugPrint('⚠️ Jadwal ${d.id} dilewati: $e');
        }
      }
      return list;
    });
  }

  /// Scan terbaru: users/{uid}/scans
  Stream<List<ScanResult>> streamRecentScans({int limit = 3}) {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value(const <ScanResult>[]);

    return _firestore
        .collection('users')
        .doc(uid)
        .collection('scans')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => ScanResult.fromMap(d.id, d.data())).toList());
  }
}