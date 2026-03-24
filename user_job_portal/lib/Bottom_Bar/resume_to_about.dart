import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:convert';

void main() => runApp(const ResumeProfileApp());

class ResumeProfileApp extends StatelessWidget {
  const ResumeProfileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true, 
        colorSchemeSeed: Colors.indigo,
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          filled: true,
          fillColor: Colors.grey.shade50,
        ),
      ),
      home: const ResumeProfilePage(),
    );
  }
}

class ResumeProfilePage extends StatefulWidget {
  const ResumeProfilePage({super.key});

  @override
  State<ResumeProfilePage> createState() => _ResumeProfilePageState();
}

class _ResumeProfilePageState extends State<ResumeProfilePage> {
  bool _isLoading = false;

  // Controllers
  final TextEditingController _eduController = TextEditingController();
  final List<TextEditingController> _skillControllers = List.generate(10, (_) => TextEditingController());
  final List<Map<String, TextEditingController>> _projectControllers = [];
  final List<Map<String, TextEditingController>> _experienceControllers = [];

  final String apiUrl = "https://nnl40391-8000.inc1.devtunnels.ms/process-cv-url";

  /// 1. ANALYZE: Fetch from Firestore -> Call API -> Map to UI
  Future<void> _handleAnalyze() async {
    setState(() => _isLoading = true);
    try {
      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null || user.email == null) throw "Please login first.";

      // Get cvUrl from Candidates/{email}
      final QuerySnapshot query = await FirebaseFirestore.instance
          .collection('Candidates')
          .where('email', isEqualTo: user.email)
          .limit(1)
          .get();

      if (query.docs.isEmpty) throw "No candidate record found for ${user.email}";
      
      final userData = query.docs.first.data() as Map<String, dynamic>;
      final String? cvUrl = userData['cvUrl'];

      if (cvUrl == null || cvUrl.isEmpty) throw "cvUrl is missing in your profile.";

      // Call FastAPI
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"url": cvUrl}),
      );

      if (response.statusCode == 200) {
        final profile = jsonDecode(response.body)['profile'];
        _mapDataToUI(profile);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Analysis Complete!")));
      } else {
        throw "Server Error: ${response.statusCode}";
      }
    } catch (e) {
      _showError(e.toString());
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// 2. MAPPING: Response -> Controllers
  void _mapDataToUI(Map<String, dynamic> data) {
    setState(() {
      // Education
      final edu = data['education'] ?? {};
      _eduController.text = "${edu['degree'] ?? ''} - ${edu['branch'] ?? ''}\n${edu['college'] ?? ''}";

      // Skills (First 10)
      final List skills = data['skills'] ?? [];
      for (int i = 0; i < 10; i++) {
        _skillControllers[i].text = i < skills.length ? skills[i].toString() : '';
      }

      // Projects (Top 3)
      _projectControllers.clear();
      final List projects = data['projects'] ?? [];
      for (var p in projects.take(3)) {
        _projectControllers.add({
          'title': TextEditingController(text: p['title'] ?? ''),
          'desc': TextEditingController(text: p['description'] ?? ''),
        });
      }

      // Experience
      _experienceControllers.clear();
      final List experiences = data['experience'] ?? [];
      for (var e in experiences) {
        String resp = (e['responsibilities'] as List?)?.join(". ") ?? e['description'] ?? '';
        _experienceControllers.add({
          'role': TextEditingController(text: "${e['role'] ?? ''} at ${e['organization'] ?? ''}"),
          'desc': TextEditingController(text: resp),
        });
      }
    });
  }

  /// 3. STORE: Save edited data to subcollection
  Future<void> _handleSave() async {
    if (_eduController.text.isEmpty && _projectControllers.isEmpty) {
      _showError("No data to save. Run Analyze first.");
      return;
    }

    setState(() => _isLoading = true);
    try {
      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null) throw "User not authenticated";

      final profileData = {
        'createdAt': FieldValue.serverTimestamp(),
        'education': _eduController.text,
        'topSkills': _skillControllers.map((c) => c.text).where((s) => s.isNotEmpty).toList(),
        'projects': _projectControllers.map((p) => {
          'title': p['title']!.text,
          'description': p['desc']!.text,
        }).toList(),
        'experience': _experienceControllers.map((e) => {
          'header': e['role']!.text,
          'details': e['desc']!.text,
        }).toList(),
      };

      // Save to Candidates/{email}/resumeProfiles
      await FirebaseFirestore.instance
          .collection('Candidates')
          .doc(user.email)
          .collection('resumeProfiles')
          .add(profileData);

      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Saved to resumeProfiles subcollection!")));
    } catch (e) {
      _showError("Save Error: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.red));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("One-Click Auto Fill", style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _handleAnalyze,
            icon: _isLoading ? const CircularProgressIndicator(strokeWidth: 2) : const Icon(Icons.document_scanner_rounded),
            tooltip: "Analyze Resume",
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader("Education", Icons.school),
            _buildField("Summary", _eduController, lines: 2),

            _sectionHeader("Top 10 Skills", Icons.bolt),
            _buildSkillsGrid(),

            _sectionHeader("Featured Projects (Top 3)", Icons.folder_special),
            if (_projectControllers.isEmpty) _buildPlaceholder("Run Analyze to map projects"),
            ..._projectControllers.map((p) => _buildItemCard(p['title']!, p['desc']!)),

            _sectionHeader("Experience", Icons.work),
            if (_experienceControllers.isEmpty) _buildPlaceholder("Run Analyze to map experience"),
            ..._experienceControllers.map((e) => _buildItemCard(e['role']!, e['desc']!)),
            
            const SizedBox(height: 100), // Bottom padding for FAB
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isLoading ? null : _handleSave,
        label: const Text("Save Profile"),
        icon: const Icon(Icons.cloud_done),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
    );
  }

  // --- Helper UI Widgets ---

  Widget _sectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Row(
        children: [
          Icon(icon, color: Colors.indigo, size: 22),
          const SizedBox(width: 10),
          Text(title.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo, letterSpacing: 1.2)),
        ],
      ),
    );
  }

  Widget _buildField(String label, TextEditingController controller, {int lines = 1}) {
    return TextField(
      controller: controller,
      maxLines: lines,
      decoration: InputDecoration(labelText: label),
    );
  }

  Widget _buildSkillsGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2, childAspectRatio: 3.2, crossAxisSpacing: 10, mainAxisSpacing: 10,
      ),
      itemCount: 10,
      itemBuilder: (context, i) => _buildField("Skill ${i + 1}", _skillControllers[i]),
    );
  }

  Widget _buildItemCard(TextEditingController title, TextEditingController desc) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(side: BorderSide(color: Colors.grey.shade200), borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            _buildField("Title/Role", title),
            const SizedBox(height: 12),
            _buildField("Description/Summary", desc, lines: 3),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholder(String text) {
    return Center(child: Text(text, style: const TextStyle(color: Colors.grey, fontStyle: FontStyle.italic)));
  }
}