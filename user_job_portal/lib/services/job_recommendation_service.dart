import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class JobRecommendationService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String _normalizeSkill(String skill) {
    String s = skill.toLowerCase();
    s = s.replaceAll(RegExp(r'[^a-z0-9+#]'), '');
    
    // Common aliases
    if (s == 'nodejs') return 'node';
    if (s == 'reactjs') return 'react';
    if (s == 'vuejs') return 'vue';
    if (s == 'c++' || s == 'cpp') return 'c++';
    
    return s;
  }

  /// Extracts string list from a dynamic field securely
  List<String> _extractStringList(dynamic field) {
    if (field is List) {
      return field.map((e) => e.toString()).toList();
    }
    return [];
  }

  /// Fetch top job recommendations based on candidate's skills
  Future<List<Map<String, dynamic>>> getTopRecommendations() async {
    final email = _auth.currentUser?.email;
    if (email == null) return [];

    // 1. Fetch Candidate's topSkills
    final resumeSnap = await _db
        .collection('Candidates')
        .doc(email)
        .collection('resumeProfiles')
        .get();

    List<String> topSkills = [];
    if (resumeSnap.docs.isNotEmpty) {
      final profileData = resumeSnap.docs.first.data();
      topSkills = _extractStringList(profileData['topSkills']);
    }

    // 2. Fetch all jobs
    final jobsSnap = await _db.collectionGroup('jobs').get();
    List<Map<String, dynamic>> allJobs = [];

    for (var doc in jobsSnap.docs) {
      final data = doc.data();
      data['id'] = doc.id;
      data['companyName'] = doc.reference.parent.parent!.id;
      data['docPath'] = doc.reference.path;
      allJobs.add(data);
    }

    // 3. Calculate Match Percentage
    for (var job in allJobs) {
      final requiredSkills = _extractStringList(job['skillsRequired']);
      double matchPercentage = 0.0;

      if (requiredSkills.isNotEmpty && topSkills.isNotEmpty) {
        int matchCount = 0;
        for (String req in requiredSkills) {
          final reqNorm = _normalizeSkill(req);
          bool matched = false;

          for (String cand in topSkills) {
            final candNorm = _normalizeSkill(cand);
            if (candNorm == reqNorm) {
              matched = true;
              break;
            }
            if (candNorm.length > 2 && reqNorm.length > 2) {
              if (candNorm.contains(reqNorm) || reqNorm.contains(candNorm)) {
                matched = true;
                break;
              }
            }
          }
          if (matched) matchCount++;
        }
        matchPercentage = (matchCount / requiredSkills.length);
      } else if (requiredSkills.isEmpty) {
        // If job has no requirements, we can give it a 100% or 0% match. We'll say 100%.
        matchPercentage = 1.0;
      }

      job['matchPercentage'] = matchPercentage;
      job['matchString'] = '${(matchPercentage * 100).toInt()}% Match';
    }

    // 4. Sort strictly descending
    allJobs.sort((a, b) {
      final aP = a['matchPercentage'] as double;
      final bP = b['matchPercentage'] as double;
      return bP.compareTo(aP);
    });

    // 5. Take top 5
    return allJobs.take(5).toList();
  }
}
