import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Required for Clipboard

class TechnicalMockInfoScreen extends StatelessWidget {
  const TechnicalMockInfoScreen({super.key});

  final String compilerUrl = "https://ide.userjobportal.ai/mock-session-v4";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: const Text("Technical Assessment", style: TextStyle(fontWeight: FontWeight.w800)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
        child: Column(
          children: [
            // 1. Laptop/Requirement Illustration Placeholder
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFEEF2FF),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Column(
                children: [
                  Icon(Icons.laptop_mac_rounded, size: 80, color: Color(0xFF4F46E5)),
                  SizedBox(height: 16),
                  Text(
                    "Laptop Required",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF1E1B4B)),
                  ),
                  SizedBox(height: 8),
                  Text(
                    "This round includes a live coding compiler. Please switch to a desktop or laptop to begin.",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF4B5563), fontSize: 14, height: 1.5),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),

            // 2. Instructions
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "HOW TO START",
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF9CA3AF), letterSpacing: 1.2),
              ),
            ),
            const SizedBox(height: 16),
            _buildStep(1, "Copy the unique session URL below."),
            _buildStep(2, "Open it in Chrome or Edge on your laptop."),
            _buildStep(3, "Grant camera & microphone permissions on the web."),

            const SizedBox(height: 40),

            // 3. URL Copy Box
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "SESSION URL",
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF9CA3AF), letterSpacing: 1.2),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.link_rounded, color: Color(0xFF4F46E5), size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      compilerUrl,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xFF1F2937), fontWeight: FontWeight.w500),
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: compilerUrl));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("URL copied to clipboard!"),
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: Color(0xFF4F46E5),
                        ),
                      );
                    },
                    icon: const Icon(Icons.content_copy_rounded, size: 20, color: Color(0xFF4F46E5)),
                    tooltip: "Copy Link",
                  ),
                ],
              ),
            ),
            
            const Spacer(),

            // 4. Footer Action
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.share_rounded, size: 18),
                label: const Text("Email this link to myself"),
                style: TextButton.styleFrom(foregroundColor: const Color(0xFF4F46E5)),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildStep(int number, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: const Color(0xFF4F46E5),
            child: Text(number.toString(), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: const TextStyle(color: Color(0xFF374151), fontSize: 14, fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }
}