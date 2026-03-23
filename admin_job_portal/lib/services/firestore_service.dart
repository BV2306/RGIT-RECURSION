import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get currentUserEmail => _auth.currentUser?.email;

  /// Get recruiter profile data from 'recruiter' collection
  Future<Map<String, dynamic>?> getRecruiterData() async {
    final email = currentUserEmail;
    if (email == null) return null;

    final doc = await _firestore.collection('recruiter').doc(email).get();
    return doc.exists ? doc.data() : null;
  }

  Future<void> addJob({
    required String companyName,
    required String role,
    required String jobDescription,
    required String educationalQualification,
    required String fieldOfEducation,
    required List<String> eligibleBranches,
    required List<String> skillsRequired,
    required double cgpaCriteria,
    required String employmentType,
    required String stipendOrSalary,
    String? internshipDuration,
  }) async {
    final email = currentUserEmail;
    if (email == null) throw Exception('User not logged in');

    final companyRef = _firestore.collection('openings').doc(companyName);

    // Ensure the parent document exists so the subcollections can be fetched properly
    await companyRef.set({
      'companyName': companyName,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await companyRef
        .collection('jobs')
        .doc(role)
        .set({
      'role': role,
      'jobDescription': jobDescription,
      'educationalQualification': educationalQualification,
      'fieldOfEducation': fieldOfEducation,
      'eligibleBranches': eligibleBranches,
      'skillsRequired': skillsRequired,
      'cgpaCriteria': cgpaCriteria,
      'employmentType': employmentType,
      'stipendOrSalary': stipendOrSalary,
      if (internshipDuration != null && internshipDuration.isNotEmpty)
        'internshipDuration': internshipDuration,
      'postedBy': email,
      'companyName': companyName,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Get jobs posted by the current recruiter (up to [limit])
  Future<List<Map<String, dynamic>>> getMyJobs({int limit = 5}) async {
    final email = currentUserEmail;
    if (email == null) return [];

    final recruiterData = await getRecruiterData();
    if (recruiterData == null) return [];

    final companyName = recruiterData['company'] as String?;
    if (companyName == null || companyName.isEmpty) return [];

    final snapshot = await _firestore
        .collection('openings')
        .doc(companyName)
        .collection('jobs')
        .where('postedBy', isEqualTo: email)
        .get();

    var jobsData = snapshot.docs.map((doc) {
      final data = doc.data();
      data['id'] = doc.id;
      return data;
    }).toList();

    // Sort locally to avoid Firebase composite index requirement
    jobsData.sort((a, b) {
      final aTime = (a['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
      final bTime = (b['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
      return bTime.compareTo(aTime); // Descending
    });

    if (jobsData.length > limit) {
      jobsData = jobsData.sublist(0, limit);
    }

    return jobsData;
  }

  /// Get all jobs posted by the current recruiter (no limit, for review tab)
  Future<List<Map<String, dynamic>>> getAllMyJobs() async {
    final email = currentUserEmail;
    if (email == null) return [];

    final recruiterData = await getRecruiterData();
    if (recruiterData == null) return [];

    final companyName = recruiterData['company'] as String?;
    if (companyName == null || companyName.isEmpty) return [];

    final snapshot = await _firestore
        .collection('openings')
        .doc(companyName)
        .collection('jobs')
        .where('postedBy', isEqualTo: email)
        .get();

    final jobsData = snapshot.docs.map((doc) {
      final data = doc.data();
      data['id'] = doc.id;
      data['companyName'] = companyName;
      return data;
    }).toList();

    // Sort locally to avoid Firebase composite index requirement
    jobsData.sort((a, b) {
      final aTime = (a['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
      final bTime = (b['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
      return bTime.compareTo(aTime); // Descending
    });

    return jobsData;
  }

  /// Get applicants for a specific job
  Future<List<Map<String, dynamic>>> getApplicants({
    required String companyName,
    required String jobRole,
  }) async {
    final snapshot = await _firestore
        .collection('openings')
        .doc(companyName)
        .collection('jobs')
        .doc(jobRole)
        .collection('applicants')
        .orderBy('appliedAt', descending: true)
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      data['id'] = doc.id;
      return data;
    }).toList();
  }
}
