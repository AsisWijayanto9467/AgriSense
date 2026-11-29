import 'package:agrisense/features/my_plant/domain/growth_recored.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/plant.dart';
import '../domain/care_schedule.dart';

class PlantRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  PlantRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  String get _uid {
    final u = _auth.currentUser;
    if (u == null) throw Exception('User belum login');
    return u.uid;
  }

  CollectionReference<Map<String, dynamic>> get _plantsRef =>
      _firestore.collection('users').doc(_uid).collection('plants');

  // ==========================================
  // CRUD TANAMAN UTAMA
  // ==========================================
  Stream<List<Plant>> streamPlants() {
    return _plantsRef
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => Plant.fromMap(d.id, d.data())).toList(),
        );
  }

  Future<Plant> addPlant(Plant plant) async {
    final doc = _plantsRef.doc();
    final newPlant = Plant(
      id: doc.id,
      userId: _uid,
      name: plant.name,
      category: plant.category,
      quantity: plant.quantity,
      location: plant.location,
      notes: plant.notes,
      photoBase64: plant.photoBase64,
      healthStatus: plant.healthStatus,
      conditionPhotoBase64: null,
      conditionNote: null,
      plantedAt: plant.plantedAt,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    await doc.set(newPlant.toMap());
    return newPlant;
  }

  Future<void> updatePlant(Plant plant) async {
    await _plantsRef.doc(plant.id).update(plant.toMap());
  }

  Future<void> deletePlant(String plantId) async {
    await _plantsRef.doc(plantId).delete();
  }

  Future<Plant?> getPlant(String plantId) async {
    final doc = await _plantsRef.doc(plantId).get();
    if (!doc.exists) return null;
    return Plant.fromMap(doc.id, doc.data()!);
  }

  // ==========================================
  // CONDITION UPDATE
  // ==========================================
  Future<void> updateCondition(
    String plantId,
    String? photoBase64,
    String note,
  ) async {
    await _plantsRef.doc(plantId).update({
      'conditionPhotoBase64': photoBase64,
      'conditionNote': note,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ==========================================
  // SCHEDULE (SUB-COLLECTION)
  // ==========================================
  // ⭐ sekarang mengembalikan id jadwal
  Future<String> addSchedule(String plantId, CareSchedule schedule) async {
    final ref = await _plantsRef
        .doc(plantId)
        .collection('schedules')
        .add(schedule.toMap());
    return ref.id;
  }

  // ⭐ BARU
  Future<List<CareSchedule>> getSchedules(String plantId) async {
    final snap = await _plantsRef.doc(plantId).collection('schedules').get();
    return snap.docs.map((d) => CareSchedule.fromMap(d.id, d.data())).toList();
  }

  // ⭐ BARU: semua jadwal milik user (untuk menjadwalkan ulang)
  Future<List<({Plant plant, CareSchedule schedule})>> getAllSchedules() async {
    final plants = await _plantsRef.get();
    final out = <({Plant plant, CareSchedule schedule})>[];
    for (final p in plants.docs) {
      final plant = Plant.fromMap(p.id, p.data());
      final schedules = await getSchedules(p.id);
      for (final s in schedules) {
        out.add((plant: plant, schedule: s));
      }
    }
    return out;
  }

  Stream<List<CareSchedule>> streamSchedules(String plantId) {
    return _plantsRef
        .doc(plantId)
        .collection('schedules')
        .orderBy('startDate', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => CareSchedule.fromMap(d.id, d.data()))
              .toList(),
        );
  }

  Future<void> deleteSchedule(String plantId, String scheduleId) async {
    await _plantsRef
        .doc(plantId)
        .collection('schedules')
        .doc(scheduleId)
        .delete();
  }

  Future<void> toggleScheduleStatus(
    String plantId,
    String scheduleId,
    bool isCompleted,
  ) async {
    await _plantsRef
        .doc(plantId)
        .collection('schedules')
        .doc(scheduleId)
        .update({'isCompleted': isCompleted});
  }

  // ==========================================
  // GROWTH TRACKING (SUB-COLLECTION)
  // ==========================================
  Future<void> addGrowthRecord(String plantId, GrowthRecord record) async {
    await _plantsRef.doc(plantId).collection('growths').add(record.toMap());
  }

  Stream<List<GrowthRecord>> streamGrowths(String plantId) {
    return _plantsRef
        .doc(plantId)
        .collection('growths')
        .orderBy('recordedAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => GrowthRecord.fromMap(d.id, d.data()))
              .toList(),
        );
  }

  Future<void> deleteGrowthRecord(String plantId, String recordId) async {
    await _plantsRef.doc(plantId).collection('growths').doc(recordId).delete();
  }
}
