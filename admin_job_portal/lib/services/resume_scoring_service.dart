import 'package:cloud_firestore/cloud_firestore.dart';
import 'leetcode_service.dart';

class ResumeScoringService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final LeetCodeService _leetCodeService = LeetCodeService();

  /// Compute resume score (0–100) for an applicant against a job's requirements.
  ///
  /// Weights:
  /// - Skill Match:      40%  (matched / required skills)
  /// - Projects:         20%  (capped at 5)
  /// - Experience:       20%  (capped at 3)
  /// - LeetCode Rating:  20%  (capped at 2500)
  ///
  /// If no LeetCode ID → redistributes 20% equally among the other 3.
  Future<Map<String, dynamic>> computeScore({
    required String email,
    required List<String> jobSkillsRequired,
  }) async {
    // 1. Fetch resumeProfiles subcollection docs
    final resumeSnap = await _firestore
        .collection('Candidates')
        .doc(email)
        .collection('resumeProfiles')
        .get();

    Map<String, dynamic> profileData = {};
    if (resumeSnap.docs.isNotEmpty) {
      profileData = resumeSnap.docs.first.data();
    }

    // 2. Fetch candidate doc for leetcode_id
    final candidateDoc =
        await _firestore.collection('Candidates').doc(email).get();
    final candidateData = candidateDoc.data() ?? {};
    final leetcodeId = candidateData['leetcode_id'] as String?;

    // --- Extract resume fields directly from root of the doc ---
    final topSkills = _extractStringList(profileData['topSkills']);
    print('Fetched topSkills: $topSkills');
    final projects = profileData['projects'] as List<dynamic>? ?? [];
    print('Fetched projects count: ${projects.length}');
    final experience = profileData['experience'] as List<dynamic>? ?? [];

    bool hasResumeData = profileData.isNotEmpty;

    // --- Skill Match Score (0–1) ---
    double skillScore = 1.0; // Default to full points if no data fetched
    if (hasResumeData && jobSkillsRequired.isNotEmpty) {
      int matchCount = 0;
      for (String required in jobSkillsRequired) {
        final reqNorm = _normalizeSkill(required);
        bool matched = false;
        
        for (String candidate in topSkills) {
          final candNorm = _normalizeSkill(candidate);
          
          if (candNorm == reqNorm) {
            matched = true;
            break;
          }
          // For longer skills, check if one contains the other (e.g. 'reactjs' and 'react.js')
          if (candNorm.length > 2 && reqNorm.length > 2) {
            if (candNorm.contains(reqNorm) || reqNorm.contains(candNorm)) {
              matched = true;
              break;
            }
          }
        }
        if (matched) matchCount++;
      }
      // Only clamp if we calculated from actual skills, otherwise defaults to 1.0
      skillScore = (matchCount / jobSkillsRequired.length).clamp(0.0, 1.0);
    }

    // --- Project Score (0–1), capped at 5 ---
    final projectScore = hasResumeData ? (projects.length / 5).clamp(0.0, 1.0) : 1.0;

    // --- Experience Score (0–1), capped at 3 ---
    final experienceScore = hasResumeData ? (experience.length / 3).clamp(0.0, 1.0) : 1.0;

    // --- LeetCode Rating Score (0–1), capped at 2500 ---
    double leetcodeScore = 0;
    bool hasLeetCode = false;
    if (leetcodeId != null && leetcodeId.trim().isNotEmpty) {
      try {
        final stats = await _leetCodeService.fetchCompleteStats(leetcodeId.trim());
        final ranking = stats['userContestRanking'];
        if (ranking != null && ranking['rating'] != null) {
          final rating = (ranking['rating'] as num).toDouble();
          leetcodeScore = (rating / 2500).clamp(0.0, 1.0);
          hasLeetCode = true;
        }
      } catch (_) {
        // LeetCode fetch failed — treat as no LeetCode
      }
    }

    // --- Weighted Total ---
    double total;
    if (hasLeetCode) {
      total = (skillScore * 40) +
          (projectScore * 20) +
          (experienceScore * 20) +
          (leetcodeScore * 20);
    } else {
      // Redistribute LeetCode 20% equally → each gets ~6.67% extra
      total = (skillScore * 46.67) +
          (projectScore * 26.67) +
          (experienceScore * 26.67);
    }

    // Round to 1 decimal
    final totalScore = double.parse(total.toStringAsFixed(1));
    
    return {
      'totalScore': totalScore,
      'skillScore': double.parse((hasLeetCode ? skillScore * 40 : skillScore * 46.67).toStringAsFixed(1)),
      'projectScore': double.parse((hasLeetCode ? projectScore * 20 : projectScore * 26.67).toStringAsFixed(1)),
      'experienceScore': double.parse((hasLeetCode ? experienceScore * 20 : experienceScore * 26.67).toStringAsFixed(1)),
      if (hasLeetCode) 'leetcodeScore': double.parse((leetcodeScore * 20).toStringAsFixed(1)),
    };
  }

  /// Store resumeScore in the applicant's subcollection document.
  Future<void> storeScore({
    required String companyName,
    required String jobRole,
    required String email,
    required Map<String, dynamic> scoreData,
  }) async {
    await _firestore
        .collection('openings')
        .doc(companyName)
        .collection('jobs')
        .doc(jobRole)
        .collection('applicants')
        .doc(email)
        .set({
          'resumeScore': scoreData['totalScore'],
          'scoreDetails': scoreData,
        }, SetOptions(merge: true));
  }

  List<String> _extractStringList(dynamic value) {
    if (value is List) {
      return value.map((e) => e.toString()).toList();
    }
    return [];
  }

  /// Normalizes a skill string to improve matching accuracy.
  /// Removes spaces, dashes, dots but keeps letters, numbers, +, #.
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
}
