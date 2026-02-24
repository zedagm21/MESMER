import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/enterprise.dart';

class EnterpriseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String collectionName = 'enterprises';

  Future<String> addEnterprise(Enterprise enterprise) async {
    try {
      final docRef =
          await _firestore.collection(collectionName).add(enterprise.toMap());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to add enterprise: $e');
    }
  }

  Stream<List<Enterprise>> getEnterprisesForCoach(String coachId) {
    return _firestore
        .collection(collectionName)
        .where('coachId', isEqualTo: coachId)
        .where('isDeleted', isEqualTo: false)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Enterprise.fromFirestore(doc)).toList());
  }

  Stream<List<Enterprise>> getAllEnterprises() {
    return _firestore
        .collection(collectionName)
        .where('isDeleted', isEqualTo: false)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Enterprise.fromFirestore(doc)).toList());
  }

  Future<Enterprise?> getEnterpriseById(String id) async {
    try {
      final doc = await _firestore.collection(collectionName).doc(id).get();
      if (doc.exists) {
        final enterprise = Enterprise.fromFirestore(doc);
        if (!enterprise.isDeleted) return enterprise;
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get enterprise: $e');
    }
  }

  Future<void> updateEnterprise(String id, Map<String, dynamic> updates) async {
    try {
      updates['updatedAt'] = Timestamp.now();
      await _firestore.collection(collectionName).doc(id).update(updates);
    } catch (e) {
      throw Exception('Failed to update enterprise: $e');
    }
  }

  Future<void> softDeleteEnterprise(String id) async {
    try {
      await _firestore.collection(collectionName).doc(id).update({
        'isDeleted': true,
        'updatedAt': Timestamp.now(),
      });
    } catch (e) {
      throw Exception('Failed to delete enterprise: $e');
    }
  }

  Future<void> batchUpdateEnterprises({
    required String sourceCoachId,
    required String destCoachId,
  }) async {
    final batch = _firestore.batch();
    final querySnapshot = await _firestore
        .collection(collectionName)
        .where('coachId', isEqualTo: sourceCoachId)
        .where('isDeleted', isEqualTo: false)
        .get();

    for (var doc in querySnapshot.docs) {
      batch.update(doc.reference, {'coachId': destCoachId});
    }

    await batch.commit();
  }

  Future<void> batchUpdateSelectedEnterprises({
    required List<String> enterpriseIds,
    required String destCoachId,
  }) async {
    if (enterpriseIds.isEmpty) return;
    final batch = _firestore.batch();
    for (var id in enterpriseIds) {
      final docRef = _firestore.collection(collectionName).doc(id);
      batch.update(docRef, {'coachId': destCoachId});
    }
    await batch.commit();
  }
}
