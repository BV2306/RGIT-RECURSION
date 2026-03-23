import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:user_job_portal/resume_to_text.dart';
import 'package:user_job_portal/services/database.service.dart';
import 'package:user_job_portal/services/leetcode_insights_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = DatabaseService();

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        title: const Text("Candidate Profile"),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: db.candidateProfile,
        builder: (context, snapshot) {
          if (snapshot.hasError)
            return const Center(child: Text("Error loading profile"));
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());

          final data = snapshot.data!.data() as Map<String, dynamic>? ?? {};

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. AUTO PROFILE SECTION
                _buildSectionLabel("Auto Profile"),
                const SizedBox(height: 10),
                _buildAutoProfileCard(context, data),

                const SizedBox(height: 30),

                // 2. PROOF OF WORK SECTION
                _buildSectionLabel("Proof of Work"),
                const SizedBox(height: 10),
                _buildSocialTile(
                  context,
                  "LeetCode",
                  data['leetcode_id'],
                  Colors.orange,
                ),
                _buildSocialTile(
                  context,
                  "GitHub",
                  data['github_id'],
                  Colors.black,
                ),
                _buildSocialTile(
                  context,
                  "GeeksforGeeks",
                  data['gfg_id'],
                  Colors.green,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAutoProfileCard(
    BuildContext context,
    Map<String, dynamic> data,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
        ],
      ),
      child: Column(
        children: [
          _profileRow(
            Icons.person,
            data['name']?.toString().toUpperCase() ?? "N/A",
          ),
          const Divider(),
          _profileRow(Icons.email, data['email'] ?? "N/A"),
          const Divider(),
          _profileRow(Icons.phone, data['phone'] ?? "N/A"),
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
            title: const Text("View Uploaded CV"),
            trailing: const Icon(Icons.open_in_new, size: 20),
            onTap: () {
              // Note: You'll need url_launcher package to implement this
              print("Opening CV: ${data['cvUrl']}");
            },
          ),
          const SizedBox(height: 15),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                backgroundColor: const Color.fromARGB(255, 14, 4, 31),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.analytics),
              label: const Text("Resume Analysis"),
              onPressed: () {},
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
  ) {
    bool isConnected = currentId != null && currentId.isNotEmpty;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: themeColor.withOpacity(0.1),
          child: Icon(Icons.link, color: themeColor),
        ),
        title: Text(
          platform,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(isConnected ? "ID: $currentId" : "Not connected"),
        trailing: isConnected
            ? const Icon(Icons.check_circle, color: Colors.green)
            : ElevatedButton(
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
        title: Text("Connect $platform"),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(hintText: "Enter $platform Username"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.isNotEmpty) {
                await DatabaseService().updateSocialId(
                  platform,
                  controller.text.trim(),
                );
                if (context.mounted) Navigator.pop(context);
              }
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: Colors.grey,
      ),
    );
  }

  Widget _profileRow(IconData icon, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.deepPurple),
          const SizedBox(width: 15),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 16))),
        ],
      ),
    );
  }
}
