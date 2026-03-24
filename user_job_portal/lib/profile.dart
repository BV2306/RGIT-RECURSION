import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:user_job_portal/Bottom_Bar/resume_to_about.dart';
import 'package:user_job_portal/services/database.service.dart';
import 'package:user_job_portal/services/leetcode_insights_screen.dart';
// Ensure this import exists for your navigation
 

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = DatabaseService();

    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      appBar: AppBar(
        title: const Text(
          "Candidate Profile",
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: const Color.fromARGB(0, 146, 165, 225),
        foregroundColor: const Color.fromARGB(255, 4, 4, 4),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: db.candidateProfile,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text("Error loading profile"));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data!.data() as Map<String, dynamic>? ?? {};

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeaderCard(data),
                const SizedBox(height: 25),
                _buildSectionLabel("AUTO PROFILE"),
                const SizedBox(height: 12),
                _buildAutoProfileCard(context, data),
                const SizedBox(height: 30),
                _buildSectionLabel("PROOF OF WORK"),
                const SizedBox(height: 12),
                _buildSocialTile(
                  context,
                  "LeetCode",
                  data['leetcode_id'],
                  const Color(0xFFFFA116),
                  Icons.code,
                ),
                _buildSocialTile(
                  context,
                  "GitHub",
                  data['github_id'],
                  const Color.fromARGB(255, 159, 192, 225),
                  Icons.terminal,
                ),
                _buildSocialTile(
                  context,
                  "GeeksforGeeks",
                  data['gfg_id'],
                  const Color(0xFF2F8D46),
                  Icons.headphones,
                ),
                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }

  // A sleek top header showing the user's initials or avatar
  Widget _buildHeaderCard(Map<String, dynamic> data) {
    String name = data['name']?.toString() ?? "Candidate";
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A1A2E), Color(0xFF16213E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 35,
            backgroundColor: Colors.white24,
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : "C",
              style: const TextStyle(fontSize: 30, color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.toUpperCase(),
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const Text(
                  "Verified Candidate",
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAutoProfileCard(BuildContext context, Map<String, dynamic> data) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 20, offset: const Offset(0, 10)),
        ],
      ),
      child: Column(
        children: [
          _profileRow(Icons.email_outlined, data['email'] ?? "N/A"),
          _profileRow(Icons.phone_android_outlined, data['phone'] ?? "N/A"),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
            leading: const Icon(Icons.description_outlined, color: Colors.redAccent),
            title: const Text("Candidate CV", style: TextStyle(fontWeight: FontWeight.w500)),
            trailing: const Icon(Icons.open_in_new_rounded, size: 18, color: Colors.grey),
            onTap: () => print("Opening CV: ${data['cvUrl']}"),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor: const Color(0xFF6366F1), // Modern Indigo
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.bolt_rounded),
                label: const Text("One-Click Resume Fill", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const ResumeProfileApp()),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSocialTile(
    BuildContext context,
    String platform,
    String? currentId,
    Color themeColor,
    IconData icon,
  ) {
    bool isConnected = currentId != null && currentId.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isConnected ? themeColor.withOpacity(0.2) : Colors.transparent),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: themeColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: themeColor, size: 24),
        ),
        title: Text(platform, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        subtitle: Text(
          isConnected ? currentId : "Connect account",
          style: TextStyle(color: isConnected ? Colors.black87 : Colors.grey),
        ),
        trailing: isConnected
            ? const Icon(Icons.verified_rounded, color: Colors.blueAccent)
            : TextButton(
                onPressed: () => _showConnectDialog(context, platform),
                child: const Text("Connect"),
              ),
        onTap: isConnected && platform == "LeetCode"
            ? () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const LeetCodeInsightsScreen(),
                    settings: RouteSettings(arguments: currentId),
                  ),
                );
              }
            : null,
      ),
    );
  }

  void _showConnectDialog(BuildContext context, String platform) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text("Connect $platform"),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: "Enter $platform Username",
            filled: true,
            fillColor: Colors.grey[100],
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.isNotEmpty) {
                await DatabaseService().updateSocialId(platform, controller.text.trim());
                if (context.mounted) Navigator.pop(context);
              }
            },
            child: const Text("Save ID"),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        color: Color(0xFF8E8E93),
        letterSpacing: 1.5,
      ),
    );
  }

  Widget _profileRow(IconData icon, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 22, color: const Color(0xFF6366F1)),
          const SizedBox(width: 15),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}