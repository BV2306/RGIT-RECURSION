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
  final List<String> _roles = ["Application Development Intern", "Flutter Developer", "UI/UX Designer", "Backend Developer"];
  final List<String> _locations = ["Mumbai", "Bangalore", "Pune", "Remote"];

  String _selectedRole = "Application Development Intern";
  String _selectedLocation = "Mumbai";
  bool _isLoading = false;

  Future<void> _activateEngine() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isLoading = true);

    try {
      // 1. Get the device token for push notifications
      String? fcmToken = await FirebaseMessaging.instance.getToken();

      // 2. Save preferences to Job_Engine collection
      await FirebaseFirestore.instance.collection('Job_Engine').doc(user.uid).set({
        'uid': user.uid,
        'email': user.email,
        'fcmToken': fcmToken,
        'expectedSalary': int.tryParse(_salaryController.text) ?? 0,
        'role': _selectedRole,
        'location': _selectedLocation,
        'isActive': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("🚀 Match Engine Activated! We'll notify you of new jobs."),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint("Error activating engine: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const Text("Job Alert Engine"), elevation: 0),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(child: Icon(Icons.radar, size: 80, color: Colors.blueAccent)),
            const SizedBox(height: 20),
            const Text("Define Your Target", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const Text("The engine will scan every new job post and alert you if it fits your profile.", 
              style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 30),

            // Salary Input
            const Text("Minimum Monthly Salary", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: _salaryController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: "e.g. 50000",
                filled: true,
                fillColor: Colors.grey[100],
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 20),

            // Role Dropdown
            const Text("Preferred Role", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildDropdown(_roles, _selectedRole, (val) => setState(() => _selectedRole = val!)),
            const SizedBox(height: 20),

            // Location Dropdown
            const Text("Work Location", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildDropdown(_locations, _selectedLocation, (val) => setState(() => _selectedLocation = val!)),

            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _activateEngine,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isLoading 
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text("START MATCH ENGINE", style: TextStyle(color: Colors.white, fontSize: 16)),
              ),
            ),
          ],
        ),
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