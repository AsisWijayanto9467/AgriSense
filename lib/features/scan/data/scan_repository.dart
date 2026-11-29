import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/scan_result.dart';

class ScanRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  ScanRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  String get _uid {
    final u = _auth.currentUser;
    if (u == null) throw Exception('User belum login');
    return u.uid;
  }

  CollectionReference<Map<String, dynamic>> get _scansRef =>
      _firestore.collection('users').doc(_uid).collection('scans');

  Future<ScanResult> saveScan(ScanResult result) async {
    final doc = _scansRef.doc();
    final newResult = ScanResult(
      id: doc.id,
      mode: result.mode,
      imageBase64: result.imageBase64,
      plantName: result.plantName,
      scientificName: result.scientificName,
      description: result.description,
      primaryFinding: result.primaryFinding,
      findingDescription: result.findingDescription,
      severity: result.severity,
      confidence: result.confidence,
      visualIndicators: result.visualIndicators,
      recommendedSteps: result.recommendedSteps,
      rawResponse: result.rawResponse,
      createdAt: DateTime.now(),
    );
    await doc.set(newResult.toMap());
    return newResult;
  }

  Stream<List<ScanResult>> streamScans() {
    return _scansRef
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => ScanResult.fromMap(d.id, d.data())).toList(),
        );
  }

  Future<void> deleteScan(String id) async {
    await _scansRef.doc(id).delete();
  }
}
