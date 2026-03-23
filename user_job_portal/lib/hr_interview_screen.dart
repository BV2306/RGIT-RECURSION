import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_tts/flutter_tts.dart'; // 1. Import TTS

class HRInterviewScreen extends StatefulWidget {
  const HRInterviewScreen({super.key});

  @override
  State<HRInterviewScreen> createState() => _HRInterviewScreenState();
}

class _HRInterviewScreenState extends State<HRInterviewScreen> {
  bool _accepted = false;
  final FlutterTts _flutterTts = FlutterTts(); // 2. Initialize TTS engine

  // Optional: Configure TTS settings in initState
  @override
  void initState() {
    super.initState();
    _initTts();
  }

 Future<void> _initTts() async {
    await _flutterTts.setLanguage("en-IN"); 
    await _flutterTts.setPitch(1.0); 
    
    await _flutterTts.setSpeechRate(0.5); 
    
    // Optional: On Android, you can try to set a specific voice 
    // to ensure it sounds more "Indian" regardless of system defaults
    if (Theme.of(context).platform == TargetPlatform.android) {
      await _flutterTts.setVoice({"name": "en-in-x-ene-network", "locale": "en-IN"});
    }
  }

  Future<void> _speak(String text) async {
    await _flutterTts.speak(text);
  }

  Future<void> _startInterview() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.microphone,
      Permission.camera,
    ].request();

    if (statuses[Permission.microphone]!.isGranted &&
        statuses[Permission.camera]!.isGranted) {
      
      // 3. Trigger the speech
      await _speak("Starting Interview of Harshad Jogdande");

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Permissions granted! Starting interview...")),
      );
      
      // Navigate to interview logic here
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Camera & microphone permissions are required.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("HR Behavioral Interview"),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white, // Improved contrast
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text(
              "Terms & Conditions",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 15),
            const Expanded(
              child: SingleChildScrollView(
                child: Text(
                  "1. Ensure you are in a quiet environment.\n"
                  "2. Camera and microphone must be enabled.\n"
                  "3. Avoid distractions and interruptions.\n"
                  "4. Feedback will be provided after the session.\n"
                  "5. Recording may be used for AI training purposes.",
                  style: TextStyle(fontSize: 14),
                ),
              ),
            ),
            Row(
              children: [
                Checkbox(
                  activeColor: Colors.orange,
                  value: _accepted,
                  onChanged: (val) {
                    setState(() {
                      _accepted = val ?? false;
                    });
                  },
                ),
                const Expanded(child: Text("I have read and accept the terms and conditions.")),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity, // Full width button
              child: ElevatedButton(
                onPressed: _accepted ? _startInterview : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey[300],
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text("Start Interview", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}