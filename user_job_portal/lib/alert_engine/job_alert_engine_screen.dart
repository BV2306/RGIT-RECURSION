import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

class JobAlertEngineScreen extends StatefulWidget {
  const JobAlertEngineScreen({super.key});

  @override
  State<JobAlertEngineScreen> createState() => _JobAlertEngineScreenState();
}

class _JobAlertEngineScreenState extends State<JobAlertEngineScreen> {
  final TextEditingController _salaryController = TextEditingController();

  final List<String> _roles = [
    "Application Development Intern",
    "Flutter Developer",
    "UI/UX Designer",
    "Backend Developer",
  ];

  final List<String> _locations = ["Mumbai", "Bangalore", "Pune", "Remote"];

  String _selectedRole = "Application Development Intern";
  String _selectedLocation = "Mumbai";

  bool _isLoading = true; 
  bool _isEngineActive = false;

  @override
  void initState() {
    super.initState();
    _checkEngineStatus();
  }

  /// 1. CHECK IF USER EXISTS IN ENGINE
  Future<void> _checkEngineStatus() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('Job_Engine')
          .doc(user.email!.toLowerCase().trim())
          .get();

      // If document exists, the engine is considered active for this user
      if (doc.exists) {
        setState(() {
          _isEngineActive = true;
          _selectedRole = doc.data()?['role'] ?? _roles[0];
          _selectedLocation = doc.data()?['location'] ?? _locations[0];
          _salaryController.text = doc.data()?['expectedSalary'].toString() ?? "";
        });
      }
    } catch (e) {
      debugPrint("Error fetching status: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// 2. START ENGINE (CREATE DOCUMENT)
  Future<void> _activateEngine() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isLoading = true);

    try {
      String email = user.email!.toLowerCase().trim();
      String? fcmToken = await FirebaseMessaging.instance.getToken();

      await FirebaseFirestore.instance.collection('Job_Engine').doc(email).set({
        'uid': user.uid,
        'email': email,
        'fcmToken': fcmToken,
        'expectedSalary': int.tryParse(_salaryController.text) ?? 0,
        'role': _selectedRole,
        'location': _selectedLocation,
        'createdAt': FieldValue.serverTimestamp(),
      });

      setState(() => _isEngineActive = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Match Engine Started! 🚀")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// 3. STOP ENGINE (DELETE DOCUMENT)
  Future<void> _stopEngine() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isLoading = true);
    String email = user.email!.toLowerCase().trim();

    try {
      // Logic change: Delete the document entirely to stop the engine
      await FirebaseFirestore.instance.collection('Job_Engine').doc(email).delete();

      setState(() => _isEngineActive = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Engine Stopped & Data Removed.")),
      );
    } catch (e) {
      debugPrint("Error stopping engine: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && !_isEngineActive) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Job Alert Engine"),
        elevation: 0.5,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: _isEngineActive ? _buildRunningUI() : _buildFormUI(),
    );
  }

  // --- UI Methods stay mostly same but reflect the new logic ---

  Widget _buildRunningUI() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.radar, size: 100, color: Colors.green),
          const SizedBox(height: 24),
          const Text("Engine Active", style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Text(
            "Searching for $_selectedRole positions.\nYour data is currently live in our matching pool.",
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey, fontSize: 16),
          ),
          const SizedBox(height: 48),
          _buildButton("STOP & DELETE DATA", Colors.red, _stopEngine),
        ],
      ),
    );
  }

  Widget _buildFormUI() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Center(child: Icon(Icons.settings_input_antenna, size: 80, color: Colors.blueAccent)),
          const SizedBox(height: 20),
          const Text("Engine Offline", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const Text("Configure your filters to start matching.", style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 30),
          _label("Minimum Monthly Salary"),
          TextField(controller: _salaryController, keyboardType: TextInputType.number, decoration: _inputStyle("e.g. 50000")),
          const SizedBox(height: 20),
          _label("Preferred Role"),
          _buildDropdown(_roles, _selectedRole, (val) => setState(() => _selectedRole = val!)),
          const SizedBox(height: 20),
          _label("Work Location"),
          _buildDropdown(_locations, _selectedLocation, (val) => setState(() => _selectedLocation = val!)),
          const SizedBox(height: 40),
          _buildButton("START MATCH ENGINE", Colors.black, _activateEngine),
        ],
      ),
    );
  }

  Widget _label(String text) => Padding(padding: const EdgeInsets.only(bottom: 8.0), child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold)));

  InputDecoration _inputStyle(String hint) => InputDecoration(hintText: hint, filled: true, fillColor: Colors.grey[100], border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none));

  Widget _buildButton(String text, Color color, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        onPressed: _isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(backgroundColor: color, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
        child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildDropdown(List<String> items, String current, ValueChanged<String?> onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(12)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: current,
          isExpanded: true,
          items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}