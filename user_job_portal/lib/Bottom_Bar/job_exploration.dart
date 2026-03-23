import 'package:flutter/material.dart';
import 'package:user_job_portal/jobs/find_jobs.dart';
import 'package:user_job_portal/profile.dart';
// Ensure you have this file created

class JobExplorationPage extends StatelessWidget {
  const JobExplorationPage({super.key});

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
              
              // Correctly passing context and hardcoded name
              _buildHeader(context, "Niraj Ukare"), 
              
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
              
              // Placeholder for Job Cards - You can add your list here later
              // _buildSampleJobCard("Machine Learning Engineer", "Google", "98% Match"),
              _buildSampleJobCard("Ai Matching Screen Coming Soon ", " ", ""),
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
          Text("$name 👋", 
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
              const Text("85%", style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
              const SizedBox(width: 15),
              Expanded(
                child: LinearProgressIndicator(
                  value: 0.85,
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
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
      ),
      child: const Row(
        children: [
          Icon(Icons.auto_awesome, color: Colors.amber, size: 30),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("AI Smart Search", style: TextStyle(fontWeight: FontWeight.bold)),
                const Text("Finding jobs that fit your CV...", style: TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSampleJobCard(String title, String company, String match) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(company, style: const TextStyle(color: Colors.grey)),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(10)),
            child: Text(match, style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12)),
          )
        ],
      ),
    );
  }
}