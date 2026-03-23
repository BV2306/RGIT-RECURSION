import 'package:flutter/material.dart';
import 'package:user_job_portal/services/leetcode.service.dart';

class LeetCodeInsightsScreen extends StatefulWidget {
  const LeetCodeInsightsScreen({super.key});

  @override
  State<LeetCodeInsightsScreen> createState() => _LeetCodeInsightsScreenState();
}

class _LeetCodeInsightsScreenState extends State<LeetCodeInsightsScreen> {
  final LeetCodeService _leetcodeService = LeetCodeService();
  Map<String, dynamic>? _data;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final String? username = ModalRoute.of(context)!.settings.arguments as String?;
      if (username != null) {
        _fetchData(username);
      }
    });
  }

  Future<void> _fetchData(String username) async {
    setState(() => _isLoading = true);
    try {
      final result = await _leetcodeService.fetchCompleteStats(username);
      setState(() => _data = result);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: ${e.toString()}")),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(title: const Text("LeetCode Insights"), centerTitle: true),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _data == null
              ? const Center(child: Text("No data found"))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildRatingCard(),
                      const SizedBox(height: 25),
                      _buildBadgesSection(), // --- NEW SECTION ---
                      const SizedBox(height: 25),
                      const Text("Questions Solved", 
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      _buildProgressSection(),
                    ],
                  ),
                ),
    );
  }

  Widget _buildRatingCard() {
    final ranking = _data?['userContestRanking'];
    if (ranking == null) return const Text("No Contest Data Found");

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Colors.orange, Colors.deepOrange]),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          const Text("Global Rating", style: TextStyle(color: Colors.white70)),
          Text("${ranking['rating'].toInt()}",
              style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Colors.white)),
          const Divider(color: Colors.white24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _statColumn("Rank", "#${ranking['globalRanking']}"),
              _statColumn("Top", "${ranking['topPercentage']}%"),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildBadgesSection() {
    final badges = _data?['matchedUser']?['badges'] as List? ?? [];
    if (badges.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Badges Earned", 
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        SizedBox(
          height: 110,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: badges.length,
            itemBuilder: (context, index) {
              final badge = badges[index];
              String iconUrl = badge['icon'];
              // Fix relative URLs if they exist
              if (!iconUrl.startsWith('http')) iconUrl = "https://leetcode.com$iconUrl";

              return Container(
                width: 90,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5)],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.network(iconUrl, height: 50, fit: BoxFit.contain),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        badge['displayName'],
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildProgressSection() {
    final questions = _data?['userProfileUserQuestionProgressV2']['numAcceptedQuestions'] as List?;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Column(
        children: [
          if (questions != null)
            ...questions.map((q) {
              final color = q['difficulty'] == "Easy" ? Colors.green : (q['difficulty'] == "Medium" ? Colors.orange : Colors.red);
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    SizedBox(width: 60, child: Text(q['difficulty'], style: TextStyle(color: color, fontWeight: FontWeight.bold))),
                    Expanded(child: LinearProgressIndicator(value: q['count'] / 500, color: color, backgroundColor: color.withOpacity(0.1))),
                    const SizedBox(width: 10),
                    Text("${q['count']}"),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _statColumn(String label, String value) {
    return Column(
      children: [
        Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }
}