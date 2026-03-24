import 'package:flutter/material.dart';
import 'package:user_job_portal/Hr_Interview/hr_interview_screen.dart';
// Ensure this import is correct based on your file structure

import 'package:user_job_portal/technical_Mock/TechnicalMockInfoScreen.dart'; 

class InterviewPrepPage extends StatelessWidget {
  const InterviewPrepPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: const Text(
          "AI Coaching",
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20, letterSpacing: -0.5),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        foregroundColor: Colors.black,
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.history_rounded, color: Colors.grey),
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Premium AI Hero Card
            _buildAICoachHero(),

            const SizedBox(height: 35),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Practice Tracks",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1F2937)),
                ),
                TextButton(
                  onPressed: () {},
                  child: const Text("View All", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF6366F1))),
                )
              ],
            ),
            const SizedBox(height: 10),

            // 2. Modern Practice Categories
            _buildPrepCard(
              title: "Technical Mock Interview",
              subtitle: "Based on your Resume & Job Description",
              icon: Icons.code_rounded,
              // Corrected: Uses gradient instead of color
              gradient: [const Color(0xFF6366F1), const Color(0xFF4F46E5)],
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const TechnicalMockInfoScreen()),
                );
              },
            ),
            _buildPrepCard(
              title: "Behavioral Round",
              subtitle: "Master STAR method scenarios",
              icon: Icons.record_voice_over_rounded,
              gradient: [const Color(0xFFF59E0B), const Color(0xFFD97706)],
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const HRInterviewScreen()),
                );
              },
            ),
            _buildPrepCard(
              title: "DSA & Problem Solving",
              subtitle: "Data Structures & Logic training",
              icon: Icons.psychology_rounded,
              gradient: [const Color(0xFF8B5CF6), const Color(0xFF7C3AED)],
              onTap: () {},
            ),

            const SizedBox(height: 35),
            // 3. Performance Insights
            const Text(
              "Recent Performance",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1F2937)),
            ),
            const SizedBox(height: 15),
            _buildPerformanceSnapshot(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildAICoachHero() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E1B4B), Color(0xFF312E81)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4338CA).withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.auto_awesome_rounded, color: Color(0xFFFDE047), size: 32),
          ),
          const SizedBox(height: 16),
          const Text(
            "Elevate Your Career",
            style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -0.5),
          ),
          const SizedBox(height: 8),
          const Text(
            "Our AI analyzes your body language, tone, and content to make you interview-ready.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFFC7D2FE), fontSize: 14, height: 1.4),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF1E1B4B),
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text("Launch Quick Mock", style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrepCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Color> gradient,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: gradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(icon, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF1F2937))),
                      const SizedBox(height: 2),
                      Text(subtitle, style: const TextStyle(color: Color(0xFF6B7280), fontSize: 13)),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Color(0xFFD1D5DB)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPerformanceSnapshot() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _scoreIndicator("Confidence", "85%", Colors.green),
          _scoreIndicator("Technical", "72%", Colors.blue),
          _scoreIndicator("Vocabulary", "64%", Colors.orange),
        ],
      ),
    );
  }

  Widget _scoreIndicator(String label, String value, Color color) {
    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              height: 60,
              width: 60,
              child: CircularProgressIndicator(
                value: double.parse(value.replaceAll('%', '')) / 100,
                strokeWidth: 6,
                backgroundColor: color.withOpacity(0.1),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
            Text(value, style: TextStyle(fontWeight: FontWeight.w900, color: color, fontSize: 13)),
          ],
        ),
        const SizedBox(height: 12),
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF4B5563))),
      ],
    );
  }
}