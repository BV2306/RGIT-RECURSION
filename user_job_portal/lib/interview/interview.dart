import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:math' as math;
import 'package:http/http.dart' as http;
import 'package:camera/camera.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';

// ─────────────────────────────────────────────
//  DATA MODEL
// ─────────────────────────────────────────────
enum InterviewState {
  initializing, // Setting up camera / STT / TTS
  aiSpeaking, //  AI is reading the question aloud
  userListening, // Mic is open, capturing user speech
  processing, //  API call in flight
  completed, //   All questions done
  error, //       Something went wrong
}

// ─────────────────────────────────────────────
//  WIDGET
// ─────────────────────────────────────────────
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
  // ── Config ──────────────────────────────────
  final String _baseUrl = "https://fc3thch8-8000.inc1.devtunnels.ms/api";
  late final String _sessionId;

  // ── Platform services ────────────────────────
  CameraController? _cameraController;
  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  // ── State ────────────────────────────────────
  InterviewState _state = InterviewState.initializing;
  String _aiText = "Preparing your interview…";
  String _userText = "";
  String _errorMsg = "";
  int _questionNumber = 0;

  // ── Animation controllers ────────────────────
  late AnimationController _pulseController; // Mic pulse while listening
  late AnimationController _waveController; // Waveform while AI speaks
  late AnimationController _fadeController; // Subtitle fade-in

  late Animation<double> _pulseAnim;
  late Animation<double> _fadeAnim;

  // ── Lifecycle ────────────────────────────────

  @override
  void initState() {
    super.initState();
    _sessionId = "session_${DateTime.now().millisecondsSinceEpoch}";

    // Pulse — used when mic is active
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.25).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Wave — used when AI is speaking
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();

    // Fade — for subtitle transitions
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeController, curve: Curves.easeIn);

    _init();
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _tts.stop();
    _stt.stop();
    _pulseController.dispose();
    _waveController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────
  //  INITIALISATION
  // ─────────────────────────────────────────────

  Future<void> _init() async {
    // 1. Permissions
    final statuses = await [Permission.camera, Permission.microphone].request();
    if (statuses.values.any((s) => s.isDenied)) {
      _setError("Camera and microphone permissions are required.");
      return;
    }

    // 2. Camera (front-facing)
    try {
      final cameras = await availableCameras();
      final front = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      _cameraController = CameraController(front, ResolutionPreset.medium,
          enableAudio: false);
      await _cameraController!.initialize();
    } catch (_) {
      // Camera is optional — continue without it
    }

    // 3. Speech-to-Text
    final sttAvailable = await _stt.initialize(
      onError: (e) => _setError("Microphone error: ${e.errorMsg}"),
    );
    if (!sttAvailable) {
      _setError("Speech recognition not available on this device.");
      return;
    }

    // 4. Text-to-Speech
    await _tts.setLanguage("en-US");
    await _tts.setSpeechRate(0.48);
    await _tts.setPitch(1.05);
    // After AI finishes speaking → auto-open mic
    _tts.setCompletionHandler(_onAiFinishedSpeaking);

    if (mounted) setState(() {});

    // 5. Kick off interview
    await _startInterview();
  }

  // ─────────────────────────────────────────────
  //  API CALLS
  // ─────────────────────────────────────────────

  Future<void> _startInterview() async {
    _updateState(InterviewState.processing);
    try {
      final res = await http
          .post(
            Uri.parse('$_baseUrl/start'),
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({
              "session_id": _sessionId,
              "job_role": widget.jobRole,
              "skills": widget.skills,
              "projects": widget.projects,
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        _questionNumber = 1;
        _handleAiResponse(data['ai_response'] ?? "Let's begin. Tell me about yourself.");
      } else {
        _setError("Server error ${res.statusCode}. Please try again.");
      }
    } catch (e) {
      _setError("Could not connect to server. Check your connection.");
    }
  }

  Future<void> _sendAnswer(String answer) async {
    if (answer.trim().isEmpty || _state == InterviewState.completed) return;

    _updateState(InterviewState.processing);

    try {
      final res = await http
          .post(
            Uri.parse('$_baseUrl/chat'),
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({
              "session_id": _sessionId,
              "user_answer": answer.trim(),
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final aiResponse = data['ai_response'] as String? ?? "";

        if (data['status'] == 'completed') {
          _handleAiResponse(aiResponse);
          _updateState(InterviewState.completed);
          _fetchReport();
        } else {
          _questionNumber++;
          _handleAiResponse(aiResponse);
        }
      } else {
        _setError("Server error ${res.statusCode}.");
      }
    } catch (e) {
      _setError("Failed to send your answer. Please try again.");
    }
  }

  Future<void> _fetchReport() async {
    try {
      final res = await http
          .post(
            Uri.parse('$_baseUrl/report'),
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({"session_id": _sessionId}),
          )
          .timeout(const Duration(seconds: 15));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (mounted) _showReportDialog(data['report'] as Map<String, dynamic>);
      }
    } catch (_) {
      // Report fetch is best-effort; don't crash on failure
    }
  }

  // ─────────────────────────────────────────────
  //  SPEECH FLOW
  // ─────────────────────────────────────────────

  void _handleAiResponse(String text) {
    _fadeController.forward(from: 0);
    setState(() {
      _aiText = text;
      _userText = "";
    });
    _updateState(InterviewState.aiSpeaking);
    _tts.speak(text);
  }

  /// Called automatically when TTS finishes reading
  void _onAiFinishedSpeaking() {
    if (_state == InterviewState.completed) return;
    _startListening();
  }

  void _startListening() {
  if (!_stt.isAvailable || _state == InterviewState.completed) return;
  _updateState(InterviewState.userListening);
  setState(() => _userText = "");

  _stt.listen(
    onResult: (result) {
      setState(() => _userText = result.recognizedWords);
      // REMOVED: result.finalResult auto-stop logic
    },
    // Set a very long duration so it doesn't timeout
    listenFor: const Duration(minutes: 5), 
    // Set pauseFor to a very high value or remove it to prevent silence-detection stops
    pauseFor: const Duration(seconds: 60), 
    partialResults: true,
    cancelOnError: true,
    listenMode: ListenMode.dictation, // Optimized for long-form talking
  );
}

  void _stopListeningAndSend() {
    _stt.stop();
    if (_userText.trim().isNotEmpty) {
      _sendAnswer(_userText);
    }
  }

  // ─────────────────────────────────────────────
  //  STATE HELPERS
  // ─────────────────────────────────────────────

  void _updateState(InterviewState s) {
    if (!mounted) return;
    setState(() => _state = s);
  }

  void _setError(String msg) {
    if (!mounted) return;
    setState(() {
      _state = InterviewState.error;
      _errorMsg = msg;
    });
  }

  // ─────────────────────────────────────────────
  //  UI
  // ─────────────────────────────────────────────

  @override
  // ── UI ─────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Only show camera background if NOT completed
          if (_state != InterviewState.completed) _buildCameraBackground(),
          _buildDarkOverlay(),
          
          // Main Content
          if (_state == InterviewState.completed)
            _buildCompletionScreen()
          else ...[
            _buildAiAvatar(),
            _buildSubtitles(),
            _buildBottomControls(),
            _buildStatusBadge(),
          ],
        ],
      ),
    );
  }

  // ── New Completion UI ─────────────────────────

  Widget _buildCompletionScreen() {
    return Center(
      child: FadeTransition(
        opacity: _fadeAnim,
        child: Padding(
          padding: const EdgeInsets.all(30.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle_outline, 
                color: Colors.greenAccent, size: 100),
              const SizedBox(height: 24),
              const Text(
                "Interview Completed",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                "Your performance analysis is ready.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 40),
              
              // Action Button to view report again or go back
              ElevatedButton.icon(
                onPressed: () => _fetchReport(), // Re-trigger report view
                icon: const Icon(Icons.bar_chart_rounded),
                label: const Text("View Detailed Report"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Return to Dashboard", 
                  style: TextStyle(color: Colors.grey)),
              )
            ],
          ),
        ),
      ),
    );
  }

  // ── Camera background ─────────────────────────

  Widget _buildCameraBackground() {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return Positioned.fill(
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF0A0A1A), Color(0xFF0D1117)],
            ),
          ),
        ),
      );
    }
    return Positioned.fill(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: _cameraController!.value.previewSize!.height,
          height: _cameraController!.value.previewSize!.width,
          child: CameraPreview(_cameraController!),
        ),
      ),
    );
  }

  Widget _buildDarkOverlay() {
    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withOpacity(0.55),
              Colors.black.withOpacity(0.35),
              Colors.black.withOpacity(0.75),
              Colors.black.withOpacity(0.95),
            ],
            stops: const [0.0, 0.3, 0.65, 1.0],
          ),
        ),
      ),
    );
  }

  // ── AI Avatar ─────────────────────────────────

  Widget _buildAiAvatar() {
    return Positioned(
      top: 70,
      left: 0,
      right: 0,
      child: Column(
        children: [
          // Avatar with animated ring when AI is speaking
          AnimatedBuilder(
            animation: _waveController,
            builder: (_, child) {
              final isSpeaking = _state == InterviewState.aiSpeaking;
              return Stack(
                alignment: Alignment.center,
                children: [
                  // Outer glow ring
                  if (isSpeaking)
                    Container(
                      width: 120 + 20 * math.sin(_waveController.value * 2 * math.pi).abs(),
                      height: 120 + 20 * math.sin(_waveController.value * 2 * math.pi).abs(),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.blueAccent.withOpacity(0.35),
                          width: 2,
                        ),
                      ),
                    ),
                  if (isSpeaking)
                    Container(
                      width: 108 + 12 * math.cos(_waveController.value * 2 * math.pi).abs(),
                      height: 108 + 12 * math.cos(_waveController.value * 2 * math.pi).abs(),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.blueAccent.withOpacity(0.55),
                          width: 1.5,
                        ),
                      ),
                    ),
                  child!,
                ],
              );
            },
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFF2979FF), Color(0xFF00B4D8)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blueAccent.withOpacity(0.5),
                    blurRadius: 20,
                    spreadRadius: 2,
                  )
                ],
              ),
              child: const CircleAvatar(
                radius: 46,
                backgroundColor: Color(0xFF0D1117),
                backgroundImage: NetworkImage(
                  'https://cdn-icons-png.flaticon.com/512/4712/4712139.png',
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _aiLabel,
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontWeight: FontWeight.w600,
              fontSize: 14,
              letterSpacing: 0.5,
            ),
          ),
          if (_questionNumber > 0 && _state != InterviewState.completed)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                "Question $_questionNumber",
                style: TextStyle(
                  color: Colors.blueAccent.withOpacity(0.8),
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }

  String get _aiLabel {
    switch (_state) {
      case InterviewState.initializing:
        return "Setting up…";
      case InterviewState.processing:
        return "Thinking…";
      case InterviewState.aiSpeaking:
        return "Speaking";
      case InterviewState.userListening:
        return "Listening to you";
      case InterviewState.completed:
        return "Interview complete";
      case InterviewState.error:
        return "Error";
    }
  }

  // ── Subtitles ─────────────────────────────────

  Widget _buildSubtitles() {
    return Positioned(
      bottom: 130,
      left: 20,
      right: 20,
      child: Column(
        children: [
          // User's live speech transcript
          AnimatedOpacity(
            opacity: _userText.isNotEmpty ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 200),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                _userText,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF64B5F6),
                  fontSize: 16,
                  fontStyle: FontStyle.italic,
                  height: 1.4,
                ),
              ),
            ),
          ),

          // AI question / subtitle
          FadeTransition(
            opacity: _fadeAnim,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.white.withOpacity(0.08),
                ),
              ),
              child: _state == InterviewState.error
                  ? Row(
                      children: [
                        const Icon(Icons.error_outline,
                            color: Colors.redAccent, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMsg,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: Colors.redAccent, fontSize: 14),
                          ),
                        ),
                      ],
                    )
                  : Text(
                      _aiText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        height: 1.55,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Bottom controls ───────────────────────────

  Widget _buildBottomControls() {
    return Positioned(
      bottom: 44,
      left: 0,
      right: 0,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Retry button (only on error)
          if (_state == InterviewState.error)
            _ControlButton(
              icon: Icons.refresh,
              label: "Retry",
              color: Colors.orange,
              onTap: _init,
            )
          else ...[
            // Stop / send current answer early
            if (_state == InterviewState.userListening)
              Padding(
                padding: const EdgeInsets.only(right: 24),
                child: _ControlButton(
                  icon: Icons.send_rounded,
                  label: "Send",
                  color: Colors.teal,
                  onTap: _stopListeningAndSend,
                  size: 26,
                ),
              ),

            // Main mic button
            _buildMicButton(),

            // Skip to next (tap to stop AI and open mic early)
            if (_state == InterviewState.aiSpeaking)
              Padding(
                padding: const EdgeInsets.only(left: 24),
                child: _ControlButton(
                  icon: Icons.skip_next_rounded,
                  label: "Skip",
                  color: Colors.grey,
                  onTap: () {
                    _tts.stop();
                    _onAiFinishedSpeaking();
                  },
                  size: 26,
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildMicButton() {
    final isListening = _state == InterviewState.userListening;
    final isProcessing = _state == InterviewState.processing ||
        _state == InterviewState.initializing;

    return AnimatedBuilder(
      animation: _pulseAnim,
      builder: (_, child) {
        final scale = isListening ? _pulseAnim.value : 1.0;
        return Transform.scale(
          scale: scale,
          child: child,
        );
      },
      child: GestureDetector(
        onTap: _state == InterviewState.completed || isProcessing
            ? null
            : isListening
                ? _stopListeningAndSend
                : null, // Tap does nothing mid-AI — use Skip
        child: Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: isListening
                  ? [Colors.redAccent, Colors.red.shade700]
                  : isProcessing
                      ? [Colors.grey.shade700, Colors.grey.shade800]
                      : _state == InterviewState.completed
                          ? [Colors.green.shade600, Colors.green.shade800]
                          : [const Color(0xFF2979FF), const Color(0xFF00B4D8)],
            ),
            boxShadow: [
              BoxShadow(
                color: (isListening ? Colors.red : Colors.blueAccent)
                    .withOpacity(0.45),
                blurRadius: 18,
                spreadRadius: 2,
              )
            ],
          ),
          child: isProcessing
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : Icon(
                  isListening
                      ? Icons.stop_rounded
                      : _state == InterviewState.completed
                          ? Icons.check_rounded
                          : Icons.mic,
                  color: Colors.white,
                  size: 32,
                ),
        ),
      ),
    );
  }

  // ── Status badge ──────────────────────────────

  Widget _buildStatusBadge() {
    if (_state == InterviewState.userListening) {
      return Positioned(
        top: MediaQuery.of(context).padding.top + 14,
        left: 0,
        right: 0,
        child: Center(
          child: AnimatedBuilder(
            animation: _pulseController,
            builder: (_, __) => Opacity(
              opacity: 0.6 + 0.4 * _pulseController.value,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.85),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.fiber_manual_record,
                        color: Colors.white, size: 10),
                    SizedBox(width: 6),
                    Text("RECORDING",
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  // ─────────────────────────────────────────────
  //  DIALOGS
  // ─────────────────────────────────────────────

  void _showReportDialog(Map<String, dynamic> report) {
    final score = report['overall_score'] ?? "N/A";
    final summary = report['summary'] as String? ?? "Interview ended.";

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: const Color(0xFF0D1117),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Color(0xFF2979FF), Color(0xFF00B4D8)],
                  ),
                ),
                child: Center(
                  child: Text(
                    "$score",
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                "Interview Complete",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                "Score: $score / 10",
                style: const TextStyle(color: Color(0xFF64B5F6), fontSize: 14),
              ),
              const SizedBox(height: 16),
              Text(
                summary,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Colors.white.withOpacity(0.75),
                    fontSize: 14,
                    height: 1.5),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2979FF),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text("Done",
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  REUSABLE CONTROL BUTTON
// ─────────────────────────────────────────────
class _ControlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final double size;

  const _ControlButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.size = 22,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withOpacity(0.18),
              border: Border.all(color: color.withOpacity(0.5)),
            ),
            child: Icon(icon, color: color, size: size),
          ),
          const SizedBox(height: 5),
          Text(label,
              style: TextStyle(
                  color: color.withOpacity(0.85),
                  fontSize: 11,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}