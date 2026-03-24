import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:camera/camera.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';

enum InterviewState {
  initializing,
  aiSpeaking,
  userListening,
  processing,
  completed,
  error,
}

class InterviewScreen extends StatefulWidget {
  final String jobRole;
  final List<String> skills;
  final List<String> projects;

  const InterviewScreen({
    super.key,
    this.jobRole = "AI & Systems Engineer",
    this.skills = const ["Python", "C++", "ReactJS", "NodeJS", "Machine Learning"],
    this.projects = const ["EduLoan Finder", "Threads AI"],
  });

  @override
  State<InterviewScreen> createState() => _InterviewScreenState();
}

class _InterviewScreenState extends State<InterviewScreen>
    with TickerProviderStateMixin {
  final String _baseUrl = "https://fc3thch8-8000.inc1.devtunnels.ms/api";

  // ✅ Session ID created ONCE and reused for ALL /api/chat calls
  late final String _sessionId;

  CameraController? _cameraController;
  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  Map<String, dynamic>? _finalReport; // To store the report data

  InterviewState _state = InterviewState.initializing;
  String _aiText = "Preparing your interview…";
  String _userText = "";
  String _errorMsg = "";
  int _questionNumber = 0;
  bool _isSending = false; // Prevents duplicate sends

  late AnimationController _pulseController;
  late AnimationController _fadeController;
  late Animation<double> _pulseAnim;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    // ✅ Session ID fixed here — never changes for the lifetime of this screen
    _sessionId = "session_${DateTime.now().millisecondsSinceEpoch}";
    debugPrint("Session created: $_sessionId");

    _pulseController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1000))
      ..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.2).animate(
        CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut));

    _fadeController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _fadeAnim =
        CurvedAnimation(parent: _fadeController, curve: Curves.easeIn);

    _init();
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _tts.stop();
    _stt.stop();
    _pulseController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────
  // INIT
  // ─────────────────────────────────────────────
  Future<void> _init() async {
    final statuses =
        await [Permission.camera, Permission.microphone].request();
    if (statuses.values.any((s) => s.isDenied)) {
      _setError("Camera & Microphone permissions are required.");
      return;
    }

    // Camera (optional — don't fail if unavailable)
    try {
      final cameras = await availableCameras();
      final front = cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.front,
          orElse: () => cameras.first);
      _cameraController = CameraController(
          front, ResolutionPreset.medium,
          enableAudio: false);
      await _cameraController!.initialize();
    } catch (e) {
      debugPrint("Camera init skipped: $e");
    }

    // STT
    final sttAvailable = await _stt.initialize(
      onError: (e) => debugPrint("STT error: ${e.errorMsg}"),
      onStatus: (s) => debugPrint("STT status: $s"),
    );
    if (!sttAvailable) {
      _setError("Speech recognition not available on this device.");
      return;
    }

    // TTS — completion handler starts listening automatically after AI speaks
    await _tts.setLanguage("en-US");
    await _tts.setSpeechRate(0.45);
    await _tts.setVolume(1.0);
    _tts.setCompletionHandler(_onTtsCompleted);

    if (mounted) setState(() {});
    await _callStart();
  }

  // ─────────────────────────────────────────────
  // STEP 1: POST /api/start
  // ─────────────────────────────────────────────
  Future<void> _callStart() async {
    _updateState(InterviewState.processing);

    try {
      debugPrint("→ POST /api/start | session: $_sessionId");

      final res = await http
          .post(
            Uri.parse('$_baseUrl/start'),
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({
              "session_id": _sessionId,        // ✅ Same session ID
              "job_role": widget.jobRole,
              "skills": widget.skills,
              "projects": widget.projects,
            }),
          )
          .timeout(const Duration(seconds: 15));

      debugPrint("← /api/start status: ${res.statusCode}");
      debugPrint("← /api/start body: ${res.body}");

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        _questionNumber = 1;
        _speakAndWait(data['ai_response'] ?? "Tell me about yourself.");
      } else {
        _setError("Server error ${res.statusCode}: ${res.body}");
      }
    } catch (e) {
      _setError("Could not reach server: $e");
    }
  }

  // ─────────────────────────────────────────────
  // STEP 2: AI speaks → listening auto-starts
  // ─────────────────────────────────────────────
  void _speakAndWait(String text) {
    _fadeController.forward(from: 0);
    setState(() {
      _aiText = text;
      _userText = "";
      _isSending = false;
    });
    _updateState(InterviewState.aiSpeaking);
    debugPrint("AI speaking Q$_questionNumber: $text");
    _tts.speak(text);
  }

  // Called automatically when TTS finishes
  void _onTtsCompleted() {
    debugPrint("TTS done. State: $_state");
    if (_state != InterviewState.aiSpeaking) return;
    Future.delayed(const Duration(milliseconds: 400), _beginListening);
  }

  // ─────────────────────────────────────────────
  // STEP 3: Listen to user
  // ─────────────────────────────────────────────
  Future<void> _beginListening() async {
    if (!mounted) return;
    if (_state == InterviewState.completed) return;
    if (_stt.isListening) await _stt.stop();

    setState(() {
      _userText = "";
      _isSending = false;
    });
    _updateState(InterviewState.userListening);
    debugPrint("Listening started…");

    await _stt.listen(
      onResult: (result) {
        if (!mounted) return;
        setState(() => _userText = result.recognizedWords);
        // We do NOT auto-send here — user must press Send button
      },
      listenFor: const Duration(minutes: 2),
      pauseFor: const Duration(seconds: 5),
      listenMode: ListenMode.dictation,
      partialResults: true,
      cancelOnError: false,
    );
  }

  // ─────────────────────────────────────────────
  // STEP 4: Send button → POST /api/chat
  // ─────────────────────────────────────────────
  Future<void> _onSendPressed() async {
    final answer = _userText.trim();

    if (_isSending) return;                        // Prevent double-tap
    if (answer.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please speak your answer first.")),
      );
      return;
    }

    // Stop listening before sending
    if (_stt.isListening) await _stt.stop();

    setState(() => _isSending = true);
    _updateState(InterviewState.processing);

    await _callChat(answer);
  }

  Future<void> _callChat(String answer) async {
    try {
      debugPrint("→ POST /api/chat | session: $_sessionId | answer: $answer");

      final res = await http
          .post(
            Uri.parse('$_baseUrl/chat'),
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({
              "session_id": _sessionId,   // ✅ Always the same session ID
              "user_answer": answer,
            }),
          )
          .timeout(const Duration(seconds: 20));

      debugPrint("← /api/chat status: ${res.statusCode}");
      debugPrint("← /api/chat body: ${res.body}");

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final status = data['status'] as String;
        final aiResponse = data['ai_response'] as String;

        if (status == 'completed') {
          _questionNumber++;
          _speakAndWait(aiResponse);
          // After TTS, _onTtsCompleted won't start listening (state = completed)
          await Future.delayed(const Duration(seconds: 1));
          _updateState(InterviewState.completed);
          _fetchReport();
        } else {
          // in_progress — next question
          _questionNumber++;
          _speakAndWait(aiResponse);
        }
      } else {
        _setError("Server error ${res.statusCode}: ${res.body}");
      }
    } catch (e) {
      _setError("Failed to send answer: $e");
    }
  }

  // ─────────────────────────────────────────────
  // REPORT
  // ─────────────────────────────────────────────
  Future<void> _fetchReport() async {
  try {
    debugPrint("→ POST /api/report | session: $_sessionId");
    final res = await http.post(
      Uri.parse('$_baseUrl/report'),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"session_id": _sessionId}),
    );

    if (res.statusCode == 200 && mounted) {
      final data = jsonDecode(res.body);
      setState(() {
        // Access the nested 'report' map based on your existing logic
        _finalReport = data['report'] as Map<String, dynamic>;
      });
    }
  } catch (e) {
    debugPrint("Report fetch error: $e");
    _setError("Failed to generate report.");
  }
}

  // ─────────────────────────────────────────────
  // HELPERS
  // ─────────────────────────────────────────────
  void _updateState(InterviewState s) {
    if (mounted) setState(() => _state = s);
  }

  void _setError(String msg) {
    debugPrint("ERROR: $msg");
    if (mounted) setState(() { _state = InterviewState.error; _errorMsg = msg; });
  }

  // ─────────────────────────────────────────────
  // UI
  // ─────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      body: SafeArea(
        child: Stack(
          children: [
            // ── Main content
            Column(
              children: [
                _buildTopBar(),
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildAvatar(),
                        const SizedBox(height: 28),
                        _buildAiText(),
                      ],
                    ),
                  ),
                ),
                _buildUserCaption(),
                const SizedBox(height: 12),
                _buildBottomBar(),
                const SizedBox(height: 24),
              ],
            ),

            // ── Floating camera
            if (_state != InterviewState.completed &&
                _state != InterviewState.error)
              _buildFloatingCamera(),

            // ── Overlays
            if (_state == InterviewState.completed) _buildCompletionOverlay(),
            if (_state == InterviewState.error) _buildErrorOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    final labels = {
      InterviewState.initializing: ("Connecting…", Colors.grey),
      InterviewState.processing: ("Processing…", Colors.orange),
      InterviewState.aiSpeaking: ("AI Speaking", Colors.teal),
      InterviewState.userListening: ("Listening…", Colors.redAccent),
      InterviewState.completed: ("Completed", Colors.green),
      InterviewState.error: ("Error", Colors.red),
    };

    final (label, color) = labels[_state]!;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text("Q$_questionNumber",
              style: const TextStyle(
                  color: Colors.white54, fontWeight: FontWeight.bold)),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              border: Border.all(color: color),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(label,
                style: TextStyle(
                    color: color, fontWeight: FontWeight.w600)),
          ),
          // Session debug (remove in production)
          Text(
            _sessionId.substring(_sessionId.length - 6),
            style:
                const TextStyle(color: Colors.white24, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    return ScaleTransition(
      scale: _state == InterviewState.aiSpeaking
          ? _pulseAnim
          : const AlwaysStoppedAnimation(1.0),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: _state == InterviewState.aiSpeaking
              ? [BoxShadow(color: Colors.teal.withOpacity(0.4), blurRadius: 30, spreadRadius: 5)]
              : [],
        ),
        child: const CircleAvatar(
          radius: 60,
          backgroundImage: NetworkImage(
              'https://cdn-icons-png.flaticon.com/512/4712/4712139.png'),
        ),
      ),
    );
  }

  Widget _buildAiText() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: FadeTransition(
        opacity: _fadeAnim,
        child: Text(
          _aiText,
          textAlign: TextAlign.center,
          style: const TextStyle(
              color: Colors.white, fontSize: 17, height: 1.5),
        ),
      ),
    );
  }

  Widget _buildUserCaption() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: _userText.isNotEmpty
            ? Colors.blueAccent.withOpacity(0.1)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _userText.isNotEmpty
              ? Colors.blueAccent.withOpacity(0.4)
              : Colors.transparent,
        ),
      ),
      child: Text(
        _userText.isNotEmpty ? "You: $_userText" : " ",
        style: const TextStyle(color: Colors.blueAccent, fontSize: 14),
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildBottomBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Re-listen button (tap mic to restart listening)
          if (_state == InterviewState.userListening)
            IconButton(
              onPressed: _beginListening,
              icon: const Icon(Icons.mic, color: Colors.redAccent, size: 32),
              tooltip: "Re-start listening",
            ),

          const SizedBox(width: 16),

          // ✅ SEND BUTTON → triggers /api/chat
          if (_state == InterviewState.userListening)
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _userText.trim().isNotEmpty
                      ? Colors.teal
                      : Colors.grey.shade700,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30)),
                ),
                icon: _isSending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.send_rounded),
                label: Text(_isSending ? "Sending…" : "Send Answer"),
                onPressed: _isSending ? null : _onSendPressed,
              ),
            ),

          // Processing spinner
          if (_state == InterviewState.processing)
            const CircularProgressIndicator(color: Colors.teal),
        ],
      ),
    );
  }

  Widget _buildFloatingCamera() {
    return Positioned(
      right: 16,
      top: 70,
      child: Container(
        width: 100,
        height: 140,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white24, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: (_cameraController?.value.isInitialized ?? false)
            ? CameraPreview(_cameraController!)
            : Container(
                color: Colors.black54,
                child: const Icon(Icons.videocam_off,
                    color: Colors.white38)),
      ),
    );
  }

  Widget _buildCompletionOverlay() {
    return Container(
      color: const Color(0xFF0D1117).withOpacity(0.97),
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_outline, color: Colors.teal, size: 90),
            SizedBox(height: 20),
            Text("Interview Complete!",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            Text("Generating your performance report…",
                style: TextStyle(color: Colors.white54, fontSize: 14)),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorOverlay() {
    return Container(
      color: Colors.black.withOpacity(0.92),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.wifi_off_rounded,
                  color: Colors.redAccent, size: 70),
              const SizedBox(height: 20),
              Text(_errorMsg,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.white70, fontSize: 15)),
              const SizedBox(height: 28),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 32, vertical: 14)),
                icon: const Icon(Icons.refresh),
                label: const Text("Retry"),
                onPressed: _callStart,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showReportDialog(Map<String, dynamic> report) {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1C2128),
        title: const Text("Your Interview Report",
            style:
                TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: report.entries.map((e) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("${e.key}: ",
                        style: const TextStyle(
                            color: Colors.teal,
                            fontWeight: FontWeight.w600)),
                    Expanded(
                      child: Text("${e.value}",
                          style:
                              const TextStyle(color: Colors.white70)),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child:
                const Text("Close", style: TextStyle(color: Colors.teal)),
          ),
        ],
      ),
    );
  }
}


