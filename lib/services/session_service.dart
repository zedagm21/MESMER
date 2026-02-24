import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/session.dart';

class SessionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String collectionName = 'sessions';

  Future<String> addSession(CoachingSession session) async {
    try {
      final docRef =
          await _firestore.collection(collectionName).add(session.toMap());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to add session: $e');
    }
  }

  Stream<List<CoachingSession>> getSessionsForEnterprise(String enterpriseId) {
    return _firestore
        .collection(collectionName)
        .where('enterpriseId', isEqualTo: enterpriseId)
        .where('isDeleted', isEqualTo: false)
        .orderBy('scheduledDate', descending: true)
        .orderBy('__name__', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CoachingSession.fromFirestore(doc))
            .toList());
  }

  Stream<List<CoachingSession>> getSessionsForCoach(String coachId) {
    return _firestore
        .collection(collectionName)
        .where('coachId', isEqualTo: coachId)
        .where('isDeleted', isEqualTo: false)
        .orderBy('scheduledDate', descending: true)
        .orderBy('__name__', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CoachingSession.fromFirestore(doc))
            .toList());
  }

  /// Upcoming: actualDate == null and scheduledDate >= start of today
  Stream<List<CoachingSession>> getUpcomingSessionsForCoach(String coachId) {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    return _firestore
        .collection(collectionName)
        .where('coachId', isEqualTo: coachId)
        .where('actualDate', isNull: true)
        .where('scheduledDate', isGreaterThanOrEqualTo: startOfDay)
        .where('isDeleted', isEqualTo: false)
        .orderBy('scheduledDate', descending: false)
        .orderBy('__name__', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CoachingSession.fromFirestore(doc))
            .toList());
  }

  /// Completed: actualDate is a non‑null timestamp, and not deleted
  Stream<List<CoachingSession>> getCompletedSessionsForCoach(String coachId) {
    final sentinel = Timestamp.fromDate(DateTime.fromMicrosecondsSinceEpoch(1));
    return _firestore
        .collection(collectionName)
        .where('coachId', isEqualTo: coachId)
        .where('isDeleted', isEqualTo: false)
        .where('actualDate', isGreaterThan: sentinel)
        .orderBy('scheduledDate', descending: true) // no secondary sort
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CoachingSession.fromFirestore(doc))
            .toList());
  }

  /// Overdue: actualDate == null and scheduledDate < start of today
  Stream<List<CoachingSession>> getOverdueSessionsForCoach(String coachId) {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    return _firestore
        .collection(collectionName)
        .where('coachId', isEqualTo: coachId)
        .where('actualDate', isNull: true)
        .where('scheduledDate', isLessThan: startOfDay)
        .where('isDeleted', isEqualTo: false)
        .orderBy('scheduledDate', descending: false)
        .orderBy('__name__', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CoachingSession.fromFirestore(doc))
            .toList());
  }

  Future<CoachingSession?> getSessionById(String id) async {
    try {
      final doc = await _firestore.collection(collectionName).doc(id).get();
      if (doc.exists) {
        final session = CoachingSession.fromFirestore(doc);
        if (!session.isDeleted) return session;
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get session: $e');
    }
  }

  Future<void> markSessionAsCompleted(String sessionId,
      {DateTime? actualDate}) async {
    try {
      await _firestore.collection(collectionName).doc(sessionId).update({
        'actualDate': Timestamp.fromDate(actualDate ?? DateTime.now()),
        'updatedAt': Timestamp.now(),
      });
    } catch (e) {
      throw Exception('Failed to complete session: $e');
    }
  }

  Future<void> updateSession(String id, Map<String, dynamic> updates) async {
    try {
      updates['updatedAt'] = Timestamp.now();
      await _firestore.collection(collectionName).doc(id).update(updates);
    } catch (e) {
      throw Exception('Failed to update session: $e');
    }
  }

  Future<void> softDeleteSession(String id) async {
    try {
      await _firestore.collection(collectionName).doc(id).update({
        'isDeleted': true,
        'updatedAt': Timestamp.now(),
      });
    } catch (e) {
      throw Exception('Failed to delete session: $e');
    }
  }

  Future<void> batchUpdateSessions({
    required String sourceCoachId,
    required String destCoachId,
  }) async {
    final batch = _firestore.batch();
    final querySnapshot = await _firestore
        .collection(collectionName)
        .where('coachId', isEqualTo: sourceCoachId)
        .where('actualDate', isNull: true)
        .where('isDeleted', isEqualTo: false)
        .get();

    for (var doc in querySnapshot.docs) {
      batch.update(doc.reference, {'coachId': destCoachId});
    }

    await batch.commit();
  }
}
