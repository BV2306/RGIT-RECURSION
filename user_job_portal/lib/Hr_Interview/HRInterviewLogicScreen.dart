import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class HRInterviewLogicScreen extends StatefulWidget {
  const HRInterviewLogicScreen({super.key});

  @override
  State<HRInterviewLogicScreen> createState() => _HRInterviewLogicScreenState();
}

class _HRInterviewLogicScreenState extends State<HRInterviewLogicScreen> {
  // Camera & AI State
  CameraController? _cameraController;
  final FlutterTts _flutterTts = FlutterTts();
  final stt.SpeechToText _speech = stt.SpeechToText();
  
  bool _isListening = false;
  String _userAnswer = "Waiting for your answer...";
  int _currentQuestionIndex = 0;

  final List<String> _questions = [
    "Tell me about yourself and your background.",
    "Why do you want to work for our company?",
    "Describe a challenging situation you faced and how you handled it.",
    "What are your greatest strengths and weaknesses?",
    "Where do you see yourself in five years?"
  ];

  @override
  void initState() {
    super.initState();
    _initializeCamera();
    _initSpeech();
    // Start the first question after a small delay
    Future.delayed(const Duration(seconds: 2), () => _askQuestion());
  }

  Future<void> _initializeCamera() async {
    final cameras = await availableCameras();
    final frontCamera = cameras.firstWhere((c) => c.lensDirection == CameraLensDirection.front);
    _cameraController = CameraController(frontCamera, ResolutionPreset.medium);
    await _cameraController!.initialize();
    if (mounted) setState(() {});
  }

  void _initSpeech() async {
    await _speech.initialize();
  }

  Future<void> _askQuestion() async {
    String question = _questions[_currentQuestionIndex];
    await _flutterTts.speak(question);
    
    // Wait for TTS to finish before listening (rough estimate or use completion handler)
    Future.delayed(const Duration(seconds: 4), () => _startListening());
  }

 void _startListening() async {
    bool available = await _speech.initialize(
      onError: (val) => debugPrint('STT Error: $val'),
      onStatus: (val) => debugPrint('STT Status: $val'),
    );

    if (available) {
      setState(() => _isListening = true);
      
      _speech.listen(
        onResult: (val) {
          setState(() {
            _userAnswer = val.recognizedWords;
            
            // 1. LOG CONTINUOUS LISTENING
            debugPrint("📍 Live Transcript: ${val.recognizedWords}");

            if (val.finalResult) {
              // 2. LOG FINAL SUBMITTED ANSWER
              debugPrint("✅ FINAL ANSWER LOGGED: ${val.recognizedWords}");
              
              _isListening = false;
              _nextQuestion();
            }
          });
        },
        listenFor: const Duration(seconds: 30), // Max time to listen per question
        pauseFor: const Duration(seconds: 5),   // Auto-stop if user is silent for 5s
        cancelOnError: true,
        partialResults: true, // Ensures we see the log while you are speaking
      );
    } else {
      debugPrint("❌ Speech recognition not available on this device.");
    }
  }

  void _nextQuestion() {
    if (_currentQuestionIndex < _questions.length - 1) {
      Future.delayed(const Duration(seconds: 2), () {
        setState(() {
          _currentQuestionIndex++;
          _userAnswer = "Waiting for your answer...";
        });
        _askQuestion();
      });
    } else {
      _flutterTts.speak("Interview completed. Thank you for your time.");
      // Navigate to results or home
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _flutterTts.stop();
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FA),
      appBar: AppBar(title: const Text("AI HR Round"), backgroundColor: Colors.white, foregroundColor: Colors.black, elevation: 0),
      body: Stack(
        children: [
          // 1. AI AGENT VIEW
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // AI Agent Image
                Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.indigo, width: 4),
                    image: const DecorationImage(
                      image: NetworkImage("https://cdn-icons-png.flaticon.com/512/4140/4140037.png"), // Static Agent Icon
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(height: 30),
                // Question Box
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 30),
                  child: Text(
                    _questions[_currentQuestionIndex],
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.indigo),
                  ),
                ),
                const SizedBox(height: 20),
                // User Transcript
                Text(
                  _isListening ? "Listening..." : "Processing Answer...",
                  style: TextStyle(color: _isListening ? Colors.red : Colors.green, fontWeight: FontWeight.bold),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(_userAnswer, textAlign: TextAlign.center, style: const TextStyle(fontStyle: FontStyle.italic)),
                ),
              ],
            ),
          ),

          // 2. FLOATING CAMERA FEED (Bottom Right)
          Positioned(
            right: 20,
            bottom: 40,
            child: Container(
              width: 120,
              height: 160,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [BoxShadow(blurRadius: 10, color: Colors.black26)],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: (_cameraController != null && _cameraController!.value.isInitialized)
                    ? CameraPreview(_cameraController!)
                    : Container(color: Colors.black, child: const Icon(Icons.videocam_off, color: Colors.white)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}