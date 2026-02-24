import 'package:cloud_firestore/cloud_firestore.dart';

class Assessment {
  final String id;
  final String enterpriseId;
  final String enterpriseName;
  final String coachId;
  final String coachName;
  final DateTime date;
  final String type; // 'Baseline', 'Quarterly', 'Follow-up'
  final Map<String, double> scores;
  final List<String> strengths;
  final List<String> weaknesses;
  final List<String> recommendations;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted; // new

  Assessment({
    required this.id,
    required this.enterpriseId,
    required this.enterpriseName,
    required this.coachId,
    required this.coachName,
    required this.date,
    required this.type,
    required this.scores,
    required this.strengths,
    required this.weaknesses,
    required this.recommendations,
    required this.status,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.isDeleted = false,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'enterpriseId': enterpriseId,
      'enterpriseName': enterpriseName,
      'coachId': coachId,
      'coachName': coachName,
      'date': Timestamp.fromDate(date),
      'type': type,
      'scores': scores,
      'strengths': strengths,
      'weaknesses': weaknesses,
      'recommendations': recommendations,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'isDeleted': isDeleted,
    };
  }

  factory Assessment.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Assessment(
      id: doc.id,
      enterpriseId: data['enterpriseId'] ?? '',
      enterpriseName: data['enterpriseName'] ?? '',
      coachId: data['coachId'] ?? '',
      coachName: data['coachName'] ?? '',
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      type: data['type'] ?? '',
      scores: Map<String, double>.from(data['scores'] ?? {}),
      strengths: List<String>.from(data['strengths'] ?? []),
      weaknesses: List<String>.from(data['weaknesses'] ?? []),
      recommendations: List<String>.from(data['recommendations'] ?? []),
      status: data['status'] ?? 'Completed',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isDeleted: data['isDeleted'] ?? false,
    );
  }
}
