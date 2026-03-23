import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';

class RegisterPage extends StatefulWidget {
  @override
  _RegisterPageState createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  
  File? _cvFile;
  bool _isLoading = false;

  // Function to pick the CV file
  Future<void> _pickCV() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx'],
    );

    if (result != null) {
      setState(() {
        _cvFile = File(result.files.single.path!);
      });
    }
  }

  // Main Sign Up Logic
  Future<void> _signUp() async {
    if (!_formKey.currentState!.validate() || _cvFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please fill all fields and upload your CV')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final String email = _emailController.text.trim(); // Store email in a variable

      // 1. Create User in Firebase Auth
      UserCredential userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: email,
        password: _passwordController.text.trim(),
      );

      String uid = userCredential.user!.uid;

      // 2. Upload CV to Firebase Storage
      String fileName = 'resumes/$uid/${DateTime.now().millisecondsSinceEpoch}.pdf';
      UploadTask uploadTask = FirebaseStorage.instance
          .ref()
          .child(fileName)
          .putFile(_cvFile!);
      
      TaskSnapshot snapshot = await uploadTask;
      String downloadUrl = await snapshot.ref.getDownloadURL();

      // 3. Store metadata in Firestore 'Candidates' Collection
      // FIX: Pass the email directly into .doc() to use it as the ID
      await FirebaseFirestore.instance
          .collection('Candidates')
          .doc(email) // <--- THIS CHANGE USES EMAIL AS DOC ID
          .set({
        'uid': uid,
        'name': _nameController.text.trim(),
        'email': email,
        'phone': _phoneController.text.trim(),
        'cvUrl': downloadUrl,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 4. Navigate to Login Page
      Navigator.pushReplacementNamed(context, '/login');

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${e.toString()}')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Candidate Register")),
      body: _isLoading 
          ? Center(child: CircularProgressIndicator()) 
          : SingleChildScrollView(
              padding: EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(controller: _nameController, decoration: InputDecoration(labelText: "Full Name")),
                    TextFormField(controller: _phoneController, decoration: InputDecoration(labelText: "Phone Number")),
                    TextFormField(controller: _emailController, decoration: InputDecoration(labelText: "Email")),
                    TextFormField(
                      controller: _passwordController, 
                      decoration: InputDecoration(labelText: "Password"),
                      obscureText: true,
                    ),
                    SizedBox(height: 20),
                    
                    // CV Upload Button
                    ElevatedButton.icon(
                      onPressed: _pickCV,
                      icon: Icon(Icons.upload_file),
                      label: Text(_cvFile == null ? "Upload CV (PDF)" : "CV Selected: ${_cvFile!.path.split('/').last}"),
                    ),
                    
                    SizedBox(height: 30),
                    ElevatedButton(
                      onPressed: _signUp,
                      child: Text("Register & Build Profile"),
                      style: ElevatedButton.styleFrom(minimumSize: Size(double.infinity, 50)),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}