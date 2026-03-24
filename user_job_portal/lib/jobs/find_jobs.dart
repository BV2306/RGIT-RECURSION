import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:user_job_portal/jobs/ApplicationSuccessPage.dart';
import 'package:user_job_portal/interview/interview.dart'; // Ensure this path is correct

// --- SERVICE LOGIC ---
class JobService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<List<Map<String, dynamic>>> searchJobs(
    String query,
    String selectedRole,
  ) {
    Query<Map<String, dynamic>> jobQuery = _db.collectionGroup('jobs');

    return jobQuery.snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) {
            var data = doc.data();
            data['id'] = doc.id;
            data['companyName'] = doc.reference.parent.parent!.id;
            data['docPath'] = doc.reference.path;
            return data;
          })
          .where((job) {
            final role = job['role']?.toString().toLowerCase() ?? "";
            final company = job['companyName']?.toString().toLowerCase() ?? "";
            final searchLower = query.toLowerCase();

            bool matchesSearch =
                role.contains(searchLower) || company.contains(searchLower);
            bool matchesChip =
                selectedRole == "All" || job['role'] == selectedRole;

            return matchesSearch && matchesChip;
          })
          .toList();
    });
  }

  // --- UPDATED APPLICATION LOGIC ---
  Future<void> applyToJob({
    required String docPath,
    required String email,
    required String name,
    required String role,
    required String companyName,
  }) async {
    final now = FieldValue.serverTimestamp();

    final applicationData = {
      'name': name,
      'email': email,
      'role': role,
      'companyName': companyName,
      'appliedAt': now,
      'status': 'Under Review',
      'statusUpdatedAt': now,
    };

    WriteBatch batch = _db.batch();

    // 1. Write to Company Collection: openings/{company}/jobs/{role}/applicants/{email}
    DocumentReference companyRef = _db
        .collection('$docPath/applicants')
        .doc(email);
    batch.set(companyRef, applicationData);

    // 2. Write to User Collection: candidates/{email}/applications/{uniqueId}
    String applicationId = "${companyName}_$role".replaceAll(' ', '_');
    DocumentReference userRef = _db
        .collection('Candidates')
        .doc(email)
        .collection('applications')
        .doc(applicationId);

    batch.set(userRef, applicationData);

    await batch.commit();
  }
}

// --- UI SECTION ---
class FindJobsPage extends StatefulWidget {
  const FindJobsPage({super.key});

  @override
  State<FindJobsPage> createState() => _FindJobsPageState();
}

class _FindJobsPageState extends State<FindJobsPage> {
  final JobService _jobService = JobService();
  final User? currentUser = FirebaseAuth.instance.currentUser;

  String _searchQuery = "";
  String _selectedRole = "All";

  final List<String> _filterRoles = [
    "All",
    "SDE-1",
    "Flutter Dev",
    "ML Engineer",
    "Data Scientist",
    "Backend",
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        title: TextField(
          onChanged: (val) => setState(() => _searchQuery = val),
          decoration: const InputDecoration(
            hintText: "Search Role or Company...",
            border: InputBorder.none,
          ),
        ),
      ),
      body: Column(
        children: [
          Container(
            height: 60,
            color: Colors.white,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 15),
              itemCount: _filterRoles.length,
              itemBuilder: (context, index) {
                String role = _filterRoles[index];
                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: ChoiceChip(
                    label: Text(role),
                    selected: _selectedRole == role,
                    onSelected: (selected) =>
                        setState(() => _selectedRole = role),
                    selectedColor: Colors.deepPurple,
                    labelStyle: TextStyle(
                      color: _selectedRole == role
                          ? Colors.white
                          : Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _jobService.searchJobs(_searchQuery, _selectedRole),
              builder: (context, snapshot) {
                if (snapshot.hasError)
                  return const Center(child: Text("Error loading jobs"));
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final jobs = snapshot.data ?? [];
                if (jobs.isEmpty)
                  return const Center(child: Text("No openings found."));

                return ListView.builder(
                  padding: const EdgeInsets.all(15),
                  itemCount: jobs.length,
                  itemBuilder: (context, index) => _buildJobCard(jobs[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJobCard(Map<String, dynamic> job) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    job['companyName'] ?? "Company",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: Colors.deepPurple,
                    ),
                  ),
                  Text(
                    job['role'] ?? "Role",
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              _badgeIndicator("95% Match", Colors.green),
            ],
          ),
          const Divider(height: 30),
          _buildInfoRow(job),
          const SizedBox(height: 15),
          _buildSkills(job['skillsRequired']),
          const SizedBox(height: 15),

          Row(
            children: [
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () async {
                    if (currentUser == null) {
                      _showMsg("Please login to apply");
                      return;
                    }

                    try {
                      await _jobService.applyToJob(
                        docPath: job['docPath'],
                        email: currentUser!.email!,
                        name: currentUser!.displayName ?? "",
                        role: job['role'] ?? "Unknown Role",
                        companyName: job['companyName'] ?? "Unknown Company",
                      );
                      _showMsg("Success! Applied to ${job['companyName']}");
                      if (context.mounted) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                const ApplicationSuccessScreen(),
                          ),
                        );
                      }
                    } catch (e) {
                      _showMsg("Application failed. Please try again.");
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    minimumSize: const Size(double.infinity, 45),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    "Apply Now",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Inside _buildJobCard ...
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () async {
                    if (currentUser == null) {
                      _showMsg("Please login first");
                      return;
                    }

                    // Show a loading indicator
                    showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (context) =>
                          const Center(child: CircularProgressIndicator()),
                    );

                    try {
                      // Fetch User Resume Data
                      final resumeData = await FirebaseFirestore.instance
                          .collection('Candidates')
                          .doc(currentUser!.email)
                          .collection('resumeProfiles')
                          .limit(1) // Get the first profile
                          .get();

                      if (context.mounted)
                        Navigator.pop(context); // Remove loading

                      List<String> userSkills = [];
                      List<String> userProjects = [];

                      if (resumeData.docs.isNotEmpty) {
                        var data = resumeData.docs.first.data();

                        // Logic: First 5 skills
                        List<dynamic> rawSkills = data['topSkills'] ?? [];
                        userSkills = rawSkills
                            .take(5)
                            .map((e) => e.toString())
                            .toList();

                        // Logic: 1st project only
                        List<dynamic> rawProjects = data['projects'] ?? [];
                        if (rawProjects.isNotEmpty) {
                          userProjects = [rawProjects.first.toString()];
                        }
                      }

                      if (context.mounted) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => InterviewScreen(
                              jobRole: job['role'] ?? "AI & Systems Engineer",
                              skills: userSkills.isNotEmpty
                                  ? userSkills
                                  : ["General"],
                              projects: userProjects.isNotEmpty
                                  ? userProjects
                                  : ["Personal Experience"],
                            ),
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) Navigator.pop(context);
                      _showMsg("Error fetching profile: $e");
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    minimumSize: const Size(double.infinity, 45),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    "Mock Interview",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showMsg(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Widget _buildInfoRow(Map<String, dynamic> job) {
    return Wrap(
      spacing: 15,
      children: [
        _iconLabel(Icons.school, job['fieldOfEducation'] ?? "N/A"),
        _iconLabel(Icons.star, "CGPA: ${job['cgpaCriteria'] ?? 'N/A'}+"),
      ],
    );
  }

  Widget _buildSkills(dynamic skills) {
    List<dynamic> list = skills is List ? skills : [];
    return Wrap(
      spacing: 6,
      children: list
          .map(
            (s) => Chip(
              label: Text(s.toString(), style: const TextStyle(fontSize: 10)),
              backgroundColor: Colors.grey.shade100,
              padding: EdgeInsets.zero,
            ),
          )
          .toList(),
    );
  }

  Widget _iconLabel(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.grey),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ],
    );
  }

  Widget _badgeIndicator(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }
}
