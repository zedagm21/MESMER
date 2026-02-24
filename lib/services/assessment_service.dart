import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/assessment.dart';
import 'package:rxdart/rxdart.dart'; // for BehaviorSubject

class AssessmentService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String collectionName = 'assessments';

  // Cache for performance score streams per coach
  final Map<String, BehaviorSubject<double>> _performanceSubjects = {};

  Future<String> addAssessment(Assessment assessment) async {
    try {
      final docRef =
          await _firestore.collection(collectionName).add(assessment.toMap());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to add assessment: $e');
    }
  }

  Stream<List<Assessment>> getAssessmentsForEnterprise(String enterpriseId) {
    return _firestore
        .collection(collectionName)
        .where('enterpriseId', isEqualTo: enterpriseId)
        .where('isDeleted', isEqualTo: false)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Assessment.fromFirestore(doc)).toList());
  }

  Stream<List<Assessment>> getAssessmentsForCoach(String coachId) {
    return _firestore
        .collection(collectionName)
        .where('coachId', isEqualTo: coachId)
        .where('isDeleted', isEqualTo: false)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Assessment.fromFirestore(doc)).toList());
  }

  /// Returns a live stream of the average performance score for a coach.
  /// Updates whenever assessments change.
  Stream<double> getAveragePerformanceForCoach(String coachId) {
    // Return cached BehaviorSubject if it exists, otherwise create a new one.
    if (!_performanceSubjects.containsKey(coachId)) {
      final subject = BehaviorSubject<double>();
      _performanceSubjects[coachId] = subject;

      // Listen to assessments stream and update subject
      getAssessmentsForCoach(coachId).listen((assessments) {
        if (assessments.isEmpty) {
          subject.add(0.0);
          return;
        }

        // Group by enterprise and take latest assessment
        final Map<String, Assessment> latestPerEnterprise = {};
        for (var a in assessments) {
          if (!latestPerEnterprise.containsKey(a.enterpriseId) ||
              a.date.isAfter(latestPerEnterprise[a.enterpriseId]!.date)) {
            latestPerEnterprise[a.enterpriseId] = a;
          }
        }

        double total = 0;
        for (var a in latestPerEnterprise.values) {
          double overall = (a.scores['finance']! +
                  a.scores['marketing']! +
                  a.scores['operations']! +
                  a.scores['hr']! +
                  a.scores['governance']!) /
              5;
          total += overall;
        }
        double average = total / latestPerEnterprise.length;
        subject.add(average);
      });
    }
    return _performanceSubjects[coachId]!.stream;
  }

  Future<Assessment?> getAssessmentById(String id) async {
    try {
      final doc = await _firestore.collection(collectionName).doc(id).get();
      if (doc.exists) {
        final assessment = Assessment.fromFirestore(doc);
        if (!assessment.isDeleted) return assessment;
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get assessment: $e');
    }
  }

  Future<void> updateAssessment(String id, Map<String, dynamic> updates) async {
    try {
      updates['updatedAt'] = Timestamp.now();
      await _firestore.collection(collectionName).doc(id).update(updates);
    } catch (e) {
      throw Exception('Failed to update assessment: $e');
    }
  }

  Future<void> softDeleteAssessment(String id) async {
    try {
      await _firestore.collection(collectionName).doc(id).update({
        'isDeleted': true,
        'updatedAt': Timestamp.now(),
      });
    } catch (e) {
      throw Exception('Failed to delete assessment: $e');
    }
  }
}
