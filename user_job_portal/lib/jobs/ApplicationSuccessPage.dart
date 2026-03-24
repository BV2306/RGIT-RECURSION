import 'package:flutter/material.dart';

class ApplicationSuccessScreen extends StatelessWidget {
  const ApplicationSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              
              // 1. Success Visual
              Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4), // Soft Emerald
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFDCFCE7), 
                    width: 8
                  ),
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF16A34A), // Rich Emerald
                  size: 80,
                ),
              ),
              
              const SizedBox(height: 48),
              
              // 2. Hardcoded Heading
              const Text(
                "Application Sent",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF111827), // Slate 900
                  letterSpacing: -1,
                ),
              ),
              
              const SizedBox(height: 16),
              
              // 3. Hardcoded Subtext
              const Text(
                "Your application has been successfully submitted. You can now track your status in the 'Applied' tab of your dashboard.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: Color(0xFF6B7280), // Slate 500
                  height: 1.6,
                ),
              ),
              
              const Spacer(),
              
              // 4. Action Button
              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton(
                  onPressed: () {
                    // This will return the user to the previous screen (the job list)
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6366F1), // Indigo 600
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: const Text(
                    "Got it, thanks!",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}