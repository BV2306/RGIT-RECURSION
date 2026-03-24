import 'dart:math';
import 'dart:ui';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:http/http.dart' as http;
import 'roadmap_model.dart';
import 'package:url_launcher/url_launcher.dart'; // Add this import at the top

class MountainRoadmapPage extends StatefulWidget {
  final String query;
  final Map<String, dynamic> profile;

  const MountainRoadmapPage({
    super.key, 
    required this.query, 
    required this.profile,
  });

  @override
  State<MountainRoadmapPage> createState() => _MountainRoadmapPageState();
}

class _MountainRoadmapPageState extends State<MountainRoadmapPage> {
  // --- Data & State Variables ---
  bool _isLoading = true;
  String _errorMessage = '';
  List<RoadmapStep> _roadmap = [];

  // --- UI Variables ---
  double _scrollProgress = 0.0;
  Path? _trackPath;
  PathMetric? _trackMetric;

  @override
  void initState() {
    super.initState();
    _fetchRoadmap();
  }

  Future<void> _fetchRoadmap() async {
    try {
      // NOTE: Use 10.0.2.2 instead of localhost if running on Android Emulator
      // Use 127.0.0.1 if running on iOS simulator or Web
      final url = Uri.parse('https://fc3thch8-8001.inc1.devtunnels.ms/generate-roadmap');
      
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'query': widget.query,
          'profile': widget.profile,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        List<dynamic> list = data['roadmap'];
        
        setState(() {
          _roadmap = list.map((e) => RoadmapStep.fromJson(e)).toList();
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = 'Server returned an error: ${response.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to connect to the backend.\nMake sure FastAPI is running.\n$e';
        _isLoading = false;
      });
    }
  }

  // --------------------------------------------------------
  // RESOURCE BOTTOM SHEET
  // --------------------------------------------------------

  void _showResourceSheet(BuildContext context, RoadmapStep step) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 50,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              step.title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.indigo,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              step.description,
              style: TextStyle(color: Colors.grey[700], fontSize: 16),
            ),
            const Divider(height: 40),
            _buildSection("🎁 Free Resources", step.freeResources, Colors.green),
            const SizedBox(height: 15),
            _buildSection("💰 Paid Resources", step.paidResources, Colors.orange),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<String> items, Color color) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color),
        ),
        const SizedBox(height: 8),
        ...items.map((item) {
          // Parse the string to separate the title from the URL
          String text = item;
          String? url;

          if (item.contains(' - http')) {
            final parts = item.split(' - ');
            url = parts.last.trim();
            text = parts.sublist(0, parts.length - 1).join(' - ');
          }

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(Icons.star, size: 16, color: color),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: InkWell(
                    onTap: url != null ? () => _launchURL(url!) : null,
                    child: Text(
                      text,
                      style: TextStyle(
                        fontSize: 15,
                        color: url != null ? Colors.blue[700] : Colors.black87,
                        decoration: url != null ? TextDecoration.underline : TextDecoration.none,
                      ),
                    ),
                  ),
                ),
                if (url != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Icon(Icons.open_in_new, size: 14, color: Colors.blue[700]),
                  )
              ],
            ),
          );
        }),
      ],
    );
  }

  // Helper method to launch the URL
  Future<void> _launchURL(String urlString) async {
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open link: $urlString')),
        );
      }
    }
  }
  // Generate the curvy path based on screen dimensions
  void _calculatePath(Size size, double stepHeight, double totalHeight) {
    if (_trackPath != null) return; 
    
    final path = Path();
    final centerX = size.width / 2;
    
    // Train starts at the very bottom center
    path.moveTo(centerX, totalHeight);
    
    double currentX = centerX;
    double currentY = totalHeight;

    for (int i = 0; i < _roadmap.length; i++) {
      double targetY = totalHeight - (i * stepHeight) - 250;
      double targetX = (i % 2 == 0) ? 60.0 : size.width - 60.0;
      
      // Perfected Cubic Bezier curve for a sweeping, curvy "S" shape
      path.cubicTo(
        currentX, currentY - (stepHeight * 0.5), 
        targetX, targetY + (stepHeight * 0.5),  
        targetX, targetY                        
      );
      
      currentX = targetX;
      currentY = targetY;
    }
    
    // Extend track to the destination marker
    path.cubicTo(
      currentX, currentY - 100,
      centerX, 180,
      centerX, 80
    ); 

    _trackPath = path;
    _trackMetric = path.computeMetrics().first;
  }

  @override
  Widget build(BuildContext context) {
    // LOADING STATE
    if (_isLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFFE8ECEF),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(color: Colors.indigo),
              const SizedBox(height: 24),
              Text(
                "Laying down the tracks for your career...",
                style: TextStyle(color: Colors.blueGrey[700], fontSize: 16, fontWeight: FontWeight.w600),
              ).animate().fade(duration: 1.seconds).shimmer(),
            ],
          ),
        ),
      );
    }

    // ERROR STATE
    if (_errorMessage.isNotEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFFE8ECEF),
        appBar: AppBar(title: const Text("Error")),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Text(
              _errorMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.redAccent, fontSize: 16),
            ),
          ),
        ),
      );
    }

    // MAIN UI STATE
    final Size size = MediaQuery.of(context).size;
    final double stepHeight = size.height * 0.45; 
    final double totalHeight = max(size.height, _roadmap.length * stepHeight + 400);

    _calculatePath(size, stepHeight, totalHeight);

    Tangent? trainTangent;
    if (_trackMetric != null) {
      double distance = _trackMetric!.length * _scrollProgress;
      trainTangent = _trackMetric!.getTangentForOffset(distance);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFE8ECEF), 
      appBar: AppBar(
        title: const Text("CAREER EXPRESS", style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5)),
        backgroundColor: Colors.white.withOpacity(0.9),
        foregroundColor: const Color(0xFF1E293B),
        elevation: 0,
        centerTitle: true,
      ),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // 1. DYNAMIC BACKGROUND
          Positioned.fill(
            child: Animate(
              onPlay: (controller) => controller.repeat(),
            ).custom(
              duration: 15.seconds,
              builder: (context, value, child) => CustomPaint(
                painter: DynamicTerrainPainter(time: value),
              ),
            ),
          ),
          
          // 2. SCROLL LISTENER & MAIN TRACK
          NotificationListener<ScrollNotification>(
            onNotification: (ScrollNotification notification) {
              if (notification.metrics.maxScrollExtent > 0) {
                setState(() {
                  _scrollProgress = (notification.metrics.pixels / notification.metrics.maxScrollExtent).clamp(0.0, 1.0);
                });
              }
              return true;
            },
            child: SingleChildScrollView(
              reverse: true,
              physics: const BouncingScrollPhysics(),
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  // THE CURVY TRAIN TRACK
                  SizedBox(
                    height: totalHeight,
                    width: size.width,
                    child: CustomPaint(
                      painter: TrainTrackPainter(
                        progress: _scrollProgress,
                        trackPath: _trackPath!,
                      ),
                    ),
                  ),

                  // THE STATIONS (PLATFORMS)
                  SizedBox(
                    height: totalHeight,
                    width: size.width,
                    child: Stack(
                      children: List.generate(_roadmap.length, (index) {
                        int dataIndex = index;
                        bool isLeft = index % 2 == 0;
                        double targetY = totalHeight - (index * stepHeight) - 250;
                        
                        return Positioned(
                          top: targetY - 60,
                          left: isLeft ? 10 : null,
                          right: !isLeft ? 10 : null,
                          child: _buildStationCard(_roadmap[dataIndex], dataIndex, isLeft),
                        );
                      }),
                    ),
                  ),

                  // THE TRAIN VEHICLE
                  if (trainTangent != null)
                    Positioned(
                      top: trainTangent.position.dy - 11,
                      left: trainTangent.position.dx - 34,
                      child: Transform.rotate(
                        angle: trainTangent.angle,
                        child: _buildTrainCar(),
                      ),
                    ),

                  // DESTINATION MARKER
                  Positioned(
                    top: 20,
                    child: Column(
                      children: [
                        const Icon(Icons.star, size: 50, color: Colors.amber),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
                          ),
                          child: const Text("FINAL DESTINATION", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                        )
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. PHYSICAL CLOUD/FOG OVERLAY
          _buildCloudOverlay(size),
        ],
      ),
    );
  }

  Widget _buildCloudOverlay(Size size) {
    return IgnorePointer(
      child: Animate(
        onPlay: (controller) => controller.repeat(),
      ).custom(
        duration: 8.seconds,
        builder: (context, timeValue, child) {
          return CustomPaint(
            size: Size(size.width, size.height * 0.40), 
            painter: CloudFogPainter(
              progress: _scrollProgress,
              time: timeValue,
            ),
          );
        },
      ),
    );
  }

  Widget _buildStationCard(RoadmapStep step, int stepNumber, bool isLeft) {
    return GestureDetector(
      onTap: () => _showResourceSheet(context, step),
      child: Container(
        width: MediaQuery.of(context).size.width * 0.75,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.blueGrey.withOpacity(0.15), width: 1.5),
          boxShadow: [
            BoxShadow(color: Colors.blueGrey.withOpacity(0.1), blurRadius: 15, offset: const Offset(0, 8)),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              bottom: 0, left: 0, right: 0,
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  color: Colors.amber[400],
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(14)),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blueGrey[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blueGrey.withOpacity(0.2)),
                    ),
                    child: const Icon(Icons.domain, color: Colors.blueGrey, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.train, size: 14, color: Colors.grey),
                            const SizedBox(width: 6),
                            Text("PLATFORM ${stepNumber + 1}", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          step.title,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1E293B), height: 1.2),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8), 
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrainCar() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28, height: 18,
          decoration: BoxDecoration(
            color: Colors.teal[700],
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: Colors.black87, width: 2),
            boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 4, offset: Offset(2, 2))],
          ),
        ),
        Container(width: 4, height: 4, color: Colors.black87),
        Container(
          width: 36, height: 22,
          decoration: BoxDecoration(
            color: Colors.red[700],
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.black87, width: 2),
            boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 4, offset: Offset(2, 2))],
          ),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(2)),
                )
              ), 
              Container(width: 10, color: Colors.red[900]), 
              Container(width: 3, color: Colors.yellowAccent), 
            ],
          ),
        ),
      ],
    );
  }
}

// --------------------------------------------------------
// PHYSICAL CLOUD / FOG PAINTER
// --------------------------------------------------------
class CloudFogPainter extends CustomPainter {
  final double progress; 
  final double time; 

  CloudFogPainter({required this.progress, required this.time});

  @override
  void paint(Canvas canvas, Size size) {
    double splitStart = 0.85; 
    double splitFactor = progress > splitStart 
        ? ((progress - splitStart) / (1.0 - splitStart)).clamp(0.0, 1.0) 
        : 0.0;

    double offset = Curves.easeOutCubic.transform(splitFactor) * (size.width * 0.8);
    double alpha = 1.0 - Curves.easeIn.transform(splitFactor);
    if (alpha <= 0.0) return;

    final Paint cloudPaint = Paint()
      ..color = const Color(0xFFF8F9FA).withOpacity(alpha)
      ..style = PaintingStyle.fill;
      
    double bob1 = sin(time * pi * 2) * 10;
    double bob2 = cos(time * pi * 2) * 12;

    canvas.drawCircle(Offset(size.width * 0.1 - offset, size.height * 0.5 + bob1), size.width * 0.4, cloudPaint);
    canvas.drawCircle(Offset(size.width * 0.3 - offset, size.height * 0.7 + bob2), size.width * 0.35, cloudPaint);
    canvas.drawCircle(Offset(size.width * 0.0 - offset, size.height * 0.9 + bob1), size.width * 0.3, cloudPaint);

    canvas.drawCircle(Offset(size.width * 0.9 + offset, size.height * 0.45 + bob2), size.width * 0.45, cloudPaint);
    canvas.drawCircle(Offset(size.width * 0.7 + offset, size.height * 0.75 + bob1), size.width * 0.35, cloudPaint);
    canvas.drawCircle(Offset(size.width * 1.0 + offset, size.height * 0.85 + bob2), size.width * 0.3, cloudPaint);

    canvas.drawRect(Rect.fromLTRB(-100, -100, (size.width / 2) - offset, size.height * 0.5), cloudPaint);
    canvas.drawRect(Rect.fromLTRB((size.width / 2) + offset, -100, size.width + 100, size.height * 0.5), cloudPaint);
  }

  @override
  bool shouldRepaint(covariant CloudFogPainter oldDelegate) => true;
}

// --------------------------------------------------------
// CURVY TRAIN TRACK PAINTER
// --------------------------------------------------------
class TrainTrackPainter extends CustomPainter {
  final double progress;
  final Path trackPath;

  TrainTrackPainter({required this.progress, required this.trackPath});

  @override
  void paint(Canvas canvas, Size size) {
    final futureTies = Paint()
      ..color = Colors.brown.withOpacity(0.2)
      ..strokeWidth = 20
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final futureRails = Paint()
      ..color = Colors.blueGrey.withOpacity(0.3)
      ..strokeWidth = 14
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final futureCenter = Paint()
      ..color = const Color(0xFFE8ECEF) 
      ..strokeWidth = 10
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(trackPath, futureTies);
    canvas.drawPath(trackPath, futureRails);
    canvas.drawPath(trackPath, futureCenter);

    Path completedPath = Path();
    for (PathMetric metric in trackPath.computeMetrics()) {
      final double extractEnd = metric.length * progress;
      if (extractEnd > 0) {
        completedPath.addPath(metric.extractPath(0, extractEnd), Offset.zero);
      }
    }

    final activeTies = Paint()
      ..color = Colors.brown[600]!
      ..strokeWidth = 20
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final activeRails = Paint()
      ..color = Colors.blueGrey[500]!
      ..strokeWidth = 14
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final activeCenter = Paint()
      ..color = const Color(0xFFE8ECEF)
      ..strokeWidth = 10
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(completedPath, activeTies);
    canvas.drawPath(completedPath, activeRails);
    canvas.drawPath(completedPath, activeCenter);
  }

  @override
  bool shouldRepaint(covariant TrainTrackPainter oldDelegate) => oldDelegate.progress != progress;
}

// --------------------------------------------------------
// DYNAMIC TERRAIN BACKGROUND PAINTER
// --------------------------------------------------------
class DynamicTerrainPainter extends CustomPainter {
  final double time; 

  DynamicTerrainPainter({required this.time});

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final Gradient gradient = LinearGradient(
      begin: Alignment(sin(time * pi * 2), cos(time * pi * 2)),
      end: Alignment(-sin(time * pi * 2), -cos(time * pi * 2)),
      colors: [
        const Color(0xFFE8ECEF),
        const Color(0xFFDFE4E8),
      ],
    );
    canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));

    final paint = Paint()
      ..color = Colors.blueGrey.withOpacity(0.03)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    double offset = time * 200; 

    for (double y = -200; y < size.height + 200; y += 60) {
      Path path = Path();
      path.moveTo(0, y + offset);
      path.quadraticBezierTo(
        size.width * 0.25, y + offset + 40, 
        size.width * 0.5, y + offset
      );
      path.quadraticBezierTo(
        size.width * 0.75, y + offset - 40, 
        size.width, y + offset
      );
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant DynamicTerrainPainter oldDelegate) => true;
}