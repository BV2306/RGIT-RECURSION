import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DatabaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // GET THE EMAIL OF THE LOGGED IN USER
  String? get userEmail => _auth.currentUser?.email;

  Stream<DocumentSnapshot> get candidateProfile {
    if (userEmail == null) {
      // Return an empty stream if no user is logged in
      return const Stream.empty();
    }
    // TARGET THE DOCUMENT BY EMAIL
    return _db.collection('Candidates').doc(userEmail).snapshots();
  }

  Future<void> updateSocialId(String platform, String socialId) async {
    if (userEmail != null) {
      return await _db.collection('Candidates').doc(userEmail).update({
        '${platform.toLowerCase()}_id': socialId,
      });
    }
  }
}