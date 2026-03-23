import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'resume_scoring_service.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get currentUserEmail => _auth.currentUser?.email;

  /// Get recruiter profile data from 'recruiter' collection
  Future<Map<String, dynamic>?> getRecruiterData() async {
    final email = currentUserEmail;
    print("email: $email");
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

  /// Get applicants for a specific job, scored and ranked
  Future<List<Map<String, dynamic>>> getApplicants({
    required String companyName,
    required String jobRole,
  }) async {
    // Fetch the job doc to get skillsRequired
    final jobDoc = await _firestore
        .collection('openings')
        .doc(companyName)
        .collection('jobs')
        .doc(jobRole)
        .get();
    final jobData = jobDoc.data() ?? {};
    final jobSkills = (jobData['skillsRequired'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];

    final snapshot = await _firestore
        .collection('openings')
        .doc(companyName)
        .collection('jobs')
        .doc(jobRole)
        .collection('applicants')
        .get();

    final List<Map<String, dynamic>> applicants = [];
    final ResumeScoringService scoringService = ResumeScoringService();

    for (var doc in snapshot.docs) {
      final email = doc.id;
      final applicationData = doc.data();

      // Fetch candidate details
      final candidateDoc =
          await _firestore.collection('Candidates').doc(email).get();
      final candidateData =
          candidateDoc.exists ? (candidateDoc.data() ?? {}) : {};

      // Fetch resumeProfiles subcollection
      final resumeSnap = await _firestore
          .collection('Candidates')
          .doc(email)
          .collection('resumeProfiles')
          .get();
      Map<String, dynamic> resumeData = {};
      if (resumeSnap.docs.isNotEmpty) {
        resumeData = resumeSnap.docs.first.data();
      }

      // Compute score if not already stored
      double score = (applicationData['resumeScore'] as num?)?.toDouble() ?? -1;
      Map<String, dynamic>? scoreDetails = applicationData['scoreDetails'] as Map<String, dynamic>?;

      if (score < 0 || scoreDetails == null) {
        final scoreData = await scoringService.computeScore(
          email: email,
          jobSkillsRequired: jobSkills,
        );
        score = (scoreData['totalScore'] as num).toDouble();
        scoreDetails = scoreData;

        await scoringService.storeScore(
          companyName: companyName,
          jobRole: jobRole,
          email: email,
          scoreData: scoreData,
        );
      }

      applicants.add({
        ...applicationData,
        ...candidateData,
        'resumeProfile': resumeData,
        'resumeScore': score,
        'scoreDetails': scoreDetails,
        'id': email,
      });
    }

    // Sort by resumeScore descending (highest first)
    applicants.sort((a, b) {
      final aScore = (a['resumeScore'] as num?) ?? 0;
      final bScore = (b['resumeScore'] as num?) ?? 0;
      return bScore.compareTo(aScore);
    });

    return applicants;
  }

  /// Update the applicant's status in the job's applicants subcollection and the candidate's personal applications subcollection
  Future<void> updateApplicantStatus({
    required String companyName,
    required String jobRole,
    required String email,
    required String newStatus,
  }) async {
    // 1. Update under the recruiter's job posting
    final applicantRef = _firestore
        .collection('openings')
        .doc(companyName)
        .collection('jobs')
        .doc(jobRole)
        .collection('applicants')
        .doc(email);
        
    await applicantRef.update({
      'status': newStatus,
      'statusUpdatedAt': FieldValue.serverTimestamp(),
    });

    // Fetch the updated document
    final docSnap = await applicantRef.get();

    // 2. Update under the candidate's personal applications tracking
    final applicationId = '${companyName}_$jobRole'.replaceAll(' ', '_');
    print(applicationId);
    try {
      if (docSnap.exists) {
        await _firestore
            .collection('Candidates')
            .doc(email)
            .collection('applications')
            .doc(applicationId)
            .set(docSnap.data()!, SetOptions(merge: true));
      }
    } catch (e) {
      // Just catch in case the document doesn't exist for some reason
      print('Failed to sync status to candidate applications: $e');
    }
  }
}
