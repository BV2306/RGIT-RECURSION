import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:user_job_portal/SkillsGap/dreamMap.dart';
import 'package:user_job_portal/jobs/find_jobs.dart';
import 'package:user_job_portal/profile.dart';
import '../services/job_recommendation_service.dart';

class JobExplorationPage extends StatefulWidget {
  const JobExplorationPage({super.key});

  @override
  State<JobExplorationPage> createState() => _JobExplorationPageState();
}

class _JobExplorationPageState extends State<JobExplorationPage> {
  final JobRecommendationService _recommendationService = JobRecommendationService();
  final JobService _jobService = JobService(); // Borrowed from find_jobs.dart for apply button
  final User? currentUser = FirebaseAuth.instance.currentUser;
  
  List<Map<String, dynamic>> _recommendedJobs = [];
  bool _isLoading = true;
  String _topMatchScore = "0%";
  double _topMatchValue = 0.0;

  @override
  void initState() {
    super.initState();
    _loadRecommendations();
  }

  Future<void> _loadRecommendations() async {
    final jobs = await _recommendationService.getTopRecommendations();
    if (mounted) {
      setState(() {
        _recommendedJobs = jobs;
        if (jobs.isNotEmpty) {
          _topMatchScore = jobs.first['matchString'];
          _topMatchValue = jobs.first['matchPercentage'];
        }
        _isLoading = false;
      });
    }
  }

  void _showMsg(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              
              // Correctly passing context and dynamically finding user name
              _buildHeader(context, currentUser?.displayName ?? "User"), 
              
              const SizedBox(height: 25),
              _buildProfileStatusCard(),

              const SizedBox(height: 30),
              _buildDiscoveryCTA(context),

              const SizedBox(height: 30),
              const Text(
                "AI Matched Opportunities",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 15),
              
              if (_isLoading)
                const Center(child: Padding(
                  padding: EdgeInsets.all(40.0),
                  child: CircularProgressIndicator(color: Colors.deepPurple),
                ))
              else if (_recommendedJobs.isEmpty)
                const Center(child: Text("Update your Profile skills to see AI Matches!"))
              else
                ..._recommendedJobs.map((job) => _buildTopJobCard(job)),
            ],
          ),
        ),
      ),
    );
  }

  // --- HELPER METHODS ---

 Widget _buildHeader(BuildContext context, String name) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Welcome back,", style: TextStyle(color: Colors.grey[600], fontSize: 16)),
          Text("Harshad  👋", 
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        ],
      ),
      // --- SEARCH AND PROFILE BUTTONS ---
      Row(
        children: [
          // 1. New Search Button
          IconButton(
            onPressed: () {
             Navigator.push(
      context, 
      MaterialPageRoute(builder: (context) => const FindJobsPage())
    );
            },
            icon: const Icon(Icons.search, color: Colors.deepPurple, size: 28),
          ),
          const SizedBox(width: 8), // Small spacing between search and profile
          
          // 2. Profile Button
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ProfileScreen(),
                  settings: const RouteSettings(name: '/profile'),
                ),
              );
            },
            child: const CircleAvatar(
              radius: 22, // Adjusted slightly to align with search icon
              backgroundColor: Colors.deepPurple,
              child: Icon(Icons.person, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    ],
  );
}

  Widget _buildProfileStatusCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Colors.deepPurple, Colors.indigo]),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("AI Profile Match Strength", style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(_topMatchScore, style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
              const SizedBox(width: 15),
              Expanded(
                child: LinearProgressIndicator(
                  value: _topMatchValue,
                  backgroundColor: Colors.white24,
                  color: Colors.greenAccent,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

Widget _buildDiscoveryCTA(BuildContext context) {
  return GestureDetector(
    // ✅ Navigation happens here
    onTap: () {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const DreamMap()),
      );
    },
    child: Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 4))
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.auto_awesome, color: Colors.amber, size: 30),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Road to Your Dream Job", 
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)
                ),
                Text(
                  "Enter Your Dream You Will get Plan", 
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600)
                ),
              ],
            ),
          ),
          // Added a small arrow to signify it's clickable
          const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
        ],
      ),
    ),
  );
}

  Widget _buildTopJobCard(Map<String, dynamic> job) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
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
                  Text(job['companyName'] ?? "Company",
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.deepPurple)),
                  Text(job['role'] ?? "Role",
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                child: Text(job['matchString'] ?? "", style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 11)),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: (job['skillsRequired'] is List ? job['skillsRequired'] as List : [])
              .take(4)
              .map((s) => Chip(
                label: Text(s.toString(), style: const TextStyle(fontSize: 10)),
                backgroundColor: Colors.grey.shade100,
                padding: EdgeInsets.zero,
              )).toList(),
          ),
          const SizedBox(height: 15),
          ElevatedButton(
            onPressed: () async {
              if (currentUser == null) {
                _showMsg("Please login to apply");
                return;
              }
              try {
                await _jobService.applyToJob(
                  docPath: job['docPath'],
                  email: currentUser!.email!,
                  name: currentUser!.displayName ?? currentUser!.email!.split('@').first,
                  role: job['role'] ?? "Unknown Role",
                  companyName: job['companyName'] ?? "Unknown Company",
                );
                _showMsg("Success! Applied to ${job['companyName']}");
              } catch (e) {
                _showMsg("Application failed. Please try again.");
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              minimumSize: const Size(double.infinity, 45),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text("Quick Apply", style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }
}