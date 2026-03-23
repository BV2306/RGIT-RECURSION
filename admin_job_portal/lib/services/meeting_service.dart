import 'package:cloud_firestore/cloud_firestore.dart';

class MeetingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Generate a unique, sanitized Jitsi room name
  String _generateRoomName(String companyName, String jobRole, String email) {
    final sanitize = (String s) => s
        .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')
        .toLowerCase();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return '${sanitize(companyName)}_${sanitize(jobRole)}_${sanitize(email.split('@').first)}_$timestamp';
  }

  /// Schedule a meeting and store it in Firestore
  Future<Map<String, dynamic>> scheduleMeeting({
    required String companyName,
    required String jobRole,
    required String applicantEmail,
    required String recruiterEmail,
    required DateTime scheduledAt,
  }) async {
    final roomName = _generateRoomName(companyName, jobRole, applicantEmail);
    final meetingUrl = 'https://meet.jit.si/$roomName';

    final meetingData = {
      'applicantEmail': applicantEmail,
      'recruiterEmail': recruiterEmail,
      'scheduledAt': Timestamp.fromDate(scheduledAt),
      'createdAt': FieldValue.serverTimestamp(),
      'roomName': roomName,
      'meetingUrl': meetingUrl,
      'status': 'scheduled',
    };

    await _firestore
        .collection('openings')
        .doc(companyName)
        .collection('jobs')
        .doc(jobRole)
        .collection('meetings')
        .doc(applicantEmail)
        .set(meetingData);

    // Also store under the candidate's doc so they can view their meetings
    final candidateMeetingId = '${companyName}_$jobRole';
    await _firestore
        .collection('Candidates')
        .doc(applicantEmail)
        .collection('meetings')
        .doc(candidateMeetingId)
        .set({
          ...meetingData,
          'companyName': companyName,
          'jobRole': jobRole,
        });

    return {...meetingData, 'scheduledAt': scheduledAt};
  }

  /// Get meeting details for a specific applicant
  Future<Map<String, dynamic>?> getMeeting({
    required String companyName,
    required String jobRole,
    required String applicantEmail,
  }) async {
    final doc = await _firestore
        .collection('openings')
        .doc(companyName)
        .collection('jobs')
        .doc(jobRole)
        .collection('meetings')
        .doc(applicantEmail)
        .get();

    if (doc.exists) {
      return doc.data();
    }
    return null;
  }

  /// Cancel a scheduled meeting
  Future<void> cancelMeeting({
    required String companyName,
    required String jobRole,
    required String applicantEmail,
  }) async {
    await _firestore
        .collection('openings')
        .doc(companyName)
        .collection('jobs')
        .doc(jobRole)
        .collection('meetings')
        .doc(applicantEmail)
        .update({'status': 'cancelled'});
  }
}
