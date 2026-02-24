import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:math';
import '../models/coach_model.dart';
import '../models/security_model.dart';
import 'security_service.dart';

class CoachService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final SecurityService _securityService = SecurityService();
  final String collectionName = 'coaches';

  String _generateRandomPassword() {
    const chars =
        'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!@#%^&*';
    final random = Random.secure();
    return String.fromCharCodes(
      Iterable.generate(
          12, (_) => chars.codeUnitAt(random.nextInt(chars.length))),
    );
  }

  Future<String> registerCoach(CoachModel coach) async {
    try {
      // Check email existence
      final emailQuery = await _firestore
          .collection(collectionName)
          .where('email', isEqualTo: coach.email)
          .get();
      if (emailQuery.docs.isNotEmpty) {
        throw Exception('Email already registered');
      }

      final tempPassword = _generateRandomPassword();

      UserCredential userCredential;
      try {
        userCredential = await _auth.createUserWithEmailAndPassword(
          email: coach.email,
          password: tempPassword,
        );
      } on FirebaseAuthException catch (e) {
        if (e.code == 'email-already-in-use') {
          throw Exception('Email already registered');
        } else {
          throw Exception('Auth registration failed: ${e.message}');
        }
      }

      final uid = userCredential.user!.uid;

      // Set role to 'coach' explicitly
      final newCoach = coach.copyWith(
        id: uid,
        role: 'coach',
      );

      await _firestore
          .collection(collectionName)
          .doc(uid)
          .set(newCoach.toMap());

      final security = SecurityModel(coachId: uid);
      final securityId = await _securityService.createSecurityRecord(security);

      await _firestore
          .collection(collectionName)
          .doc(uid)
          .update({'securityId': securityId});

      await _auth.sendPasswordResetEmail(email: coach.email);

      return uid;
    } catch (e) {
      throw Exception('Failed to register coach: $e');
    }
  }

  Future<CoachModel?> loginCoach(String email, String password) async {
    try {
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      DocumentSnapshot doc = await _firestore
          .collection(collectionName)
          .doc(userCredential.user!.uid)
          .get();

      if (doc.exists) {
        return CoachModel.fromFirestore(doc);
      }
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'wrong-password') {
        return null;
      }
      throw Exception('Login failed: ${e.message}');
    } catch (e) {
      throw Exception('Unexpected error: $e');
    }
  }

  Stream<List<CoachModel>> getCoaches() {
    return _firestore
        .collection(collectionName)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => CoachModel.fromFirestore(doc)).toList());
  }

  Future<CoachModel?> getCoachById(String coachId) async {
    try {
      DocumentSnapshot doc =
          await _firestore.collection(collectionName).doc(coachId).get();
      if (doc.exists) {
        return CoachModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get coach: $e');
    }
  }

  Future<Map<String, dynamic>?> getCoachWithSecurity(String coachId) async {
    try {
      final coach = await getCoachById(coachId);
      if (coach == null) return null;

      SecurityModel? security;
      if (coach.securityId != null) {
        security = await _securityService.getSecurityById(coach.securityId!);
      }

      return {
        'coach': coach,
        'security': security,
      };
    } catch (e) {
      throw Exception('Failed to get coach with security: $e');
    }
  }

  Future<void> updateCoach(String coachId, Map<String, dynamic> updates) async {
    try {
      updates['updatedAt'] = Timestamp.now();
      await _firestore.collection(collectionName).doc(coachId).update(updates);
    } catch (e) {
      throw Exception('Failed to update coach: $e');
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }
  // Add these methods to existing CoachService

  /// Get all active coaches (stream)
  Stream<List<CoachModel>> getActiveCoaches() {
    return _firestore
        .collection(collectionName)
        .where('accountStatus', isEqualTo: 'Active')
        .orderBy('fullName')
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => CoachModel.fromFirestore(doc)).toList());
  }

  /// Deactivate a coach (soft delete)
  Future<void> deactivateCoach(String coachId) async {
    try {
      await _firestore.collection(collectionName).doc(coachId).update({
        'accountStatus': 'Inactive',
        'updatedAt': Timestamp.now(),
      });
      // Optionally disable Firebase Auth user (requires Admin SDK)
    } catch (e) {
      throw Exception('Failed to deactivate coach: $e');
    }
  }
}
