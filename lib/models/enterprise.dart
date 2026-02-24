import 'package:cloud_firestore/cloud_firestore.dart';

class Enterprise {
  final String id;
  final String coachId;
  final String businessName;
  final String ownerName;
  final String? gender; // new
  final String sector;
  final String location;
  final String phone;
  final String? email; // new
  final String status;
  final DateTime registrationDate;
  final Map<String, double> scores;
  final List<String> priorities;
  final String? imageUrl;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;

  Enterprise({
    required this.id,
    required this.coachId,
    required this.businessName,
    required this.ownerName,
    this.gender,
    required this.sector,
    required this.location,
    required this.phone,
    this.email,
    required this.status,
    required this.registrationDate,
    required this.scores,
    required this.priorities,
    this.imageUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.isDeleted = false,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'coachId': coachId,
      'businessName': businessName,
      'ownerName': ownerName,
      'gender': gender,
      'sector': sector,
      'location': location,
      'phone': phone,
      'email': email,
      'status': status,
      'registrationDate': Timestamp.fromDate(registrationDate),
      'scores': scores,
      'priorities': priorities,
      'imageUrl': imageUrl,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'isDeleted': isDeleted,
    };
  }

  factory Enterprise.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Enterprise(
      id: doc.id,
      coachId: data['coachId'] ?? '',
      businessName: data['businessName'] ?? '',
      ownerName: data['ownerName'] ?? '',
      gender: data['gender'],
      sector: data['sector'] ?? '',
      location: data['location'] ?? '',
      phone: data['phone'] ?? '',
      email: data['email'],
      status: data['status'] ?? '',
      registrationDate:
          (data['registrationDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      scores: Map<String, double>.from(data['scores'] ?? {}),
      priorities: List<String>.from(data['priorities'] ?? []),
      imageUrl: data['imageUrl'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isDeleted: data['isDeleted'] ?? false,
    );
  }

  double get financeScore => scores['finance'] ?? 0;
  double get marketingScore => scores['marketing'] ?? 0;
  double get operationsScore => scores['operations'] ?? 0;
  double get hrScore => scores['hr'] ?? 0;
  double get governanceScore => scores['governance'] ?? 0;
  double get overallScore =>
      (financeScore +
          marketingScore +
          operationsScore +
          hrScore +
          governanceScore) /
      5;
}
