import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Sign up with Email and Password
  Future<UserCredential?> signUpWithEmailAndPassword({
    required String email,
    required String password,
    required String name,
    required int age,
    required String company, // e.g., 'Google'
    required String location,
    required String fields,
  }) async {
    try {
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Save additional user info to Firestore 'recruiter' collection
      if (userCredential.user != null) {
        await _firestore.collection('recruiter').doc(email).set({
          'name': name,
          'email': email,
          'age': age,
          'company': company,
          'location': location,
          'fields': fields,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      return userCredential;
    } on FirebaseAuthException catch (e) {
      throw Exception(e.message ?? "An error occurred during sign up");
    }
  }

  // Sign in with Email and Password
  Future<UserCredential?> signInWithEmailAndPassword(String email, String password) async {
    try {
      return await _auth.signInWithEmailAndPassword(email: email, password: password);
    } on FirebaseAuthException catch (e) {
      throw Exception(e.message ?? "An error occurred during log in");
    }
  }

  // Sign Out
  Future<void> signOut() async {
    await _auth.signOut();
  }



  // Auth State Stream
  Stream<User?> get user => _auth.authStateChanges();
}
