import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:intl/intl.dart';
import '../services/leetcode_service.dart';
import '../services/firestore_service.dart';
import '../services/meeting_service.dart';
import '../services/jitsi_service.dart';

class ApplicantDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> applicant;
  final String companyName;
  final String jobRole;

  const ApplicantDetailsScreen({
    super.key, 
    required this.applicant,
    required this.companyName,
    required this.jobRole,
  });

  @override
  State<ApplicantDetailsScreen> createState() => _ApplicantDetailsScreenState();
}

class _ApplicantDetailsScreenState extends State<ApplicantDetailsScreen> {
  late Map<String, dynamic> _applicant;
  bool _isUpdating = false;
  bool _hasStatusChanged = false;
  Map<String, dynamic>? _meetingData;
  bool _isLoadingMeeting = false;
  final MeetingService _meetingService = MeetingService();
  final JitsiService _jitsiService = JitsiService();

  @override
  void initState() {
    super.initState();
    _applicant = Map<String, dynamic>.from(widget.applicant);
    _loadMeeting();
  }

  Future<void> _loadMeeting() async {
    final status = (_applicant['status'] as String?)?.toLowerCase() ?? '';
    if (status != 'qualified to online interview' && status != 'qualified' && status != 'interview scheduled') return;

    setState(() => _isLoadingMeeting = true);
    try {
      final data = await _meetingService.getMeeting(
        companyName: widget.companyName,
        jobRole: widget.jobRole,
        applicantEmail: _applicant['id'],
      );
      if (mounted) {
        setState(() {
          _meetingData = data;
          _isLoadingMeeting = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingMeeting = false);
    }
  }

  Future<void> _scheduleInterview() async {
    // Pick date
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (date == null || !mounted) return;

    // Pick time
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 10, minute: 0),
    );
    if (time == null || !mounted) return;

    final scheduledAt = DateTime(date.year, date.month, date.day, time.hour, time.minute);

    setState(() => _isUpdating = true);
    try {
      final recruiterEmail = FirestoreService().currentUserEmail ?? 'recruiter@company.com';
      final result = await _meetingService.scheduleMeeting(
        companyName: widget.companyName,
        jobRole: widget.jobRole,
        applicantEmail: _applicant['id'],
        recruiterEmail: recruiterEmail,
        scheduledAt: scheduledAt,
      );

      // Update applicant status to Interview Scheduled
      await FirestoreService().updateApplicantStatus(
        companyName: widget.companyName,
        jobRole: widget.jobRole,
        email: _applicant['id'],
        newStatus: 'Interview Scheduled',
      );

      // Trigger n8n webhook for email notification
      try {
        debugPrint('Preparing to send webhook...');
        final formattedDate = DateFormat('EEE, dd MMM yyyy – hh:mm a').format(scheduledAt);
        final webhookUrl = "https://vansh-bhatt.app.n8n.cloud/webhook-test/schedule-interview";
        final applicantName = _applicant['name'] ?? 'Applicant';
        final applicantEmail = _applicant['id'] ?? '';
        final meetingMessage = 'Your online interview is scheduled for $formattedDate. Please log in to your candidate portal at the scheduled time to join the video call.';
        
        final response = await http.post(
          Uri.parse(webhookUrl),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'email': applicantEmail,
            'name': applicantName,
            'message': meetingMessage,
          }),
        );
        debugPrint('Webhook response status: ${response.statusCode}');
        debugPrint('Webhook response body: ${response.body}');
      } catch (e) {
        debugPrint('Webhook error Exception: $e');
      }

      setState(() {
        _meetingData = result;
        _applicant['status'] = 'Interview Scheduled';
        _hasStatusChanged = true;
        _isUpdating = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Interview scheduled successfully!')),
        );
      }
    } catch (e) {
      setState(() => _isUpdating = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error scheduling: $e')),
        );
      }
    }
  }

  Future<void> _joinCall() async {
    if (_meetingData == null) return;
    final recruiterData = await FirestoreService().getRecruiterData();
    final displayName = recruiterData?['name'] ?? 'Recruiter';
    final email = FirestoreService().currentUserEmail ?? '';

    await _jitsiService.joinMeeting(
      roomName: _meetingData!['roomName'],
      displayName: displayName,
      email: email,
    );
  }

  Future<void> _updateStatus(String newStatus) async {
    setState(() => _isUpdating = true);
    try {
      await FirestoreService().updateApplicantStatus(
        companyName: widget.companyName,
        jobRole: widget.jobRole,
        email: _applicant['id'],
        newStatus: newStatus,
      );
      setState(() {
        _applicant['status'] = newStatus;
        _hasStatusChanged = true;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Status updated to \$newStatus')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: Colors.red, content: Text('Error updating status: \$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Determine the resume URL (prioritizing cvUrl from Candidates collection)
    final resumeUrl = _applicant['cvUrl'] ?? _applicant['resumeUrl'] ?? _applicant['resume'] ?? 
                      _applicant['resumeLink'] ?? _applicant['cv'];

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (didPop) return;
        Navigator.pop(context, _hasStatusChanged);
      },
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.pop(context, _hasStatusChanged),
            ),
            title: const Text('Applicant Profile'),
          backgroundColor: Colors.white,
          foregroundColor: Colors.blueGrey[800],
          elevation: 0.5,
          bottom: const TabBar(
            labelColor: Colors.blueAccent,
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.blueAccent,
            tabs: [
              Tab(text: 'Overview', icon: Icon(Icons.person_outline)),
              Tab(text: 'Resume', icon: Icon(Icons.description_outlined)),
            ],
          ),
        ),
        backgroundColor: Colors.grey[100],
        body: TabBarView(
          children: [
            _buildOverviewTab(),
            _buildResumeViewer(resumeUrl),
          ],
        ),
      ),
    ));
  }

  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: _buildApplicantHeader(),
          ),
          if (_applicant['scoreDetails'] != null) ...[
            const SizedBox(height: 16),
            _buildScoreBreakdown(),
          ],
          const SizedBox(height: 16),
          if (_applicant['leetcode_id'] != null && _applicant['leetcode_id'].toString().trim().isNotEmpty)
            _buildLeetCodeSection(_applicant['leetcode_id'].toString().trim()),
          const SizedBox(height: 16),
          _buildReviewActions(),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildScoreBreakdown() {
    final details = _applicant['scoreDetails'] as Map<String, dynamic>?;
    if (details == null) return const SizedBox.shrink();

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.analytics_outlined, color: Colors.indigo[400]),
                const SizedBox(width: 8),
                const Text(
                  'Score Breakdown',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                Text(
                  'Total: ${details['totalScore'] ?? 0}/100',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.indigo[700]),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatColumn('Skills', '${details['skillScore'] ?? 0}', Colors.blue),
                _buildStatColumn('Projects', '${details['projectScore'] ?? 0}', Colors.teal),
                _buildStatColumn('Experience', '${details['experienceScore'] ?? 0}', Colors.orange),
                if (details['leetcodeScore'] != null)
                  _buildStatColumn('LeetCode', '${details['leetcodeScore']}', Colors.deepPurple),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewActions() {
    final currentStatus = (_applicant['status'] as String?)?.toLowerCase() ?? 'under review';
    
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Review Actions',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            if (currentStatus == 'interview scheduled')
              _buildMeetingCard()
            else if (currentStatus == 'qualified to online interview' || currentStatus == 'qualified')
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(8)),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle, color: Colors.green),
                        const SizedBox(width: 8),
                        Expanded(child: Text('Qualified to Online Interview', style: TextStyle(color: Colors.green[700], fontWeight: FontWeight.bold))),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_isLoadingMeeting)
                    const Center(child: CircularProgressIndicator(strokeWidth: 2))
                  else if (_meetingData != null && _meetingData!['status'] == 'scheduled')
                    _buildMeetingCard()
                  else
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.indigo,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: _isUpdating ? null : _scheduleInterview,
                      icon: _isUpdating
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.calendar_month),
                      label: Text(_isUpdating ? 'Scheduling...' : 'Schedule Interview', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                ],
              )
            else if (currentStatus == 'rejected')
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(8)),
                child: Row(
                  children: [
                    const Icon(Icons.cancel, color: Colors.red),
                    const SizedBox(width: 8),
                    Expanded(child: Text('Applicant has been Rejected', style: TextStyle(color: Colors.red[700], fontWeight: FontWeight.bold))),
                  ],
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: BorderSide(color: Colors.red.shade200),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: _isUpdating ? null : () => _updateStatus('Rejected'),
                      child: const Text('Reject', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: _isUpdating ? null : () => _updateStatus('Qualified to Online Interview'),
                      child: _isUpdating
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Text('Accept (Interview)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMeetingCard() {
    if (_meetingData == null) return const SizedBox.shrink();
    
    DateTime? scheduledAt;
    final raw = _meetingData!['scheduledAt'];
    if (raw is DateTime) {
      scheduledAt = raw;
    } else if (raw != null && raw.runtimeType.toString().contains('Timestamp')) {
      scheduledAt = (raw as dynamic).toDate();
    }

    final formattedDate = scheduledAt != null
        ? DateFormat('EEE, dd MMM yyyy – hh:mm a').format(scheduledAt)
        : 'Date not set';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.indigo.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.indigo.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.videocam, color: Colors.indigo[700]),
              const SizedBox(width: 8),
              Text('Interview Scheduled', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.indigo[800])),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.access_time, size: 18, color: Colors.indigo[400]),
              const SizedBox(width: 6),
              Text(formattedDate, style: TextStyle(color: Colors.indigo[600], fontSize: 14)),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: _joinCall,
              icon: const Icon(Icons.video_call),
              label: const Text('Join Video Call', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApplicantHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: Colors.blueAccent.withValues(alpha: 0.1),
            child: Text(
              (_applicant['name'] ?? 'U')[0].toUpperCase(),
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.blueAccent,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _applicant['name'] ?? 'Unknown Applicant',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.email_outlined, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _applicant['id'] ?? 'No email provided', 
                        style: TextStyle(
                          fontSize: 15,
                          color: Colors.grey[700],
                        ),
                      ),
                    ),
                  ],
                ),
                if (_applicant['phone'] != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.phone_outlined, size: 16, color: Colors.grey[600]),
                      const SizedBox(width: 6),
                      Text(
                        _applicant['phone'].toString(),
                        style: TextStyle(fontSize: 15, color: Colors.grey[700]),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                if (_applicant['cgpa'] != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'CGPA: ${_applicant['cgpa']}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.green[700],
                      ),
                    ),
                  ),
                if (_applicant['resumeScore'] != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.deepPurple.shade50,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Score: ${_applicant['resumeScore']}/100',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.deepPurple[700],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeetCodeSection(String username) {
    return FutureBuilder<Map<String, dynamic>>(
      future: LeetCodeService().fetchCompleteStats(username),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Card(
            elevation: 0,
            child: Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }
        if (snapshot.hasError) {
          return Card(
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: Text(
                  'Error loading LeetCode data for $username\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            ),
          );
        }

        final data = snapshot.data;
        if (data == null) return const SizedBox.shrink();

        final ranking = data['userContestRanking'];
        final progressList = data['userProfileUserQuestionProgressV2']?['numAcceptedQuestions'] as List<dynamic>? ?? [];
        final matchedUser = data['matchedUser'];
        final badges = matchedUser?['badges'] as List<dynamic>? ?? [];

        int easy = 0, medium = 0, hard = 0, total = 0;
        for (var p in progressList) {
          final count = p['count'] ?? 0;
          if (p['difficulty'] == 'EASY') easy = count;
          if (p['difficulty'] == 'MEDIUM') medium = count;
          if (p['difficulty'] == 'HARD') hard = count;
        }
        total = easy + medium + hard;

        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(Icons.code, color: Colors.orange[700]),
                    const SizedBox(width: 10),
                    const Text(
                      'LeetCode Profile',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        username,
                        style: TextStyle(fontSize: 13, color: Colors.orange[800], fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                if (ranking != null) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatColumn('Rating', '${ranking['rating']?.round() ?? 'N/A'}', Colors.deepPurple),
                      _buildStatColumn('Global Rank', '${ranking['globalRanking'] ?? 'N/A'}', Colors.blue),
                      _buildStatColumn('Top %', '${ranking['topPercentage'] ?? 'N/A'}%', Colors.green),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Divider(),
                  ),
                ],
                const Text(
                  'Problems Solved',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatColumn('Easy', '$easy', Colors.teal),
                    _buildStatColumn('Medium', '$medium', Colors.orange),
                    _buildStatColumn('Hard', '$hard', Colors.red),
                    _buildStatColumn('Total', '$total', Colors.blueGrey[800]!),
                  ],
                ),
                if (badges.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Divider(),
                  ),
                  const Text(
                    'Badges',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: badges.map((b) {
                        String? iconUrl = b['medal']?['config']?['iconGif'] ?? b['icon'];
                        if (iconUrl != null && iconUrl.startsWith('/static/')) {
                          iconUrl = 'https://leetcode.com\$iconUrl';
                        }

                        return Container(
                          width: 100,
                          margin: const EdgeInsets.only(right: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade50,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              iconUrl != null && iconUrl.isNotEmpty
                                  ? Image.network(
                                      iconUrl,
                                      width: 48,
                                      height: 48,
                                      errorBuilder: (c, e, s) => const Icon(Icons.workspace_premium, color: Colors.amber, size: 40),
                                    )
                                  : const Icon(Icons.workspace_premium, color: Colors.amber, size: 40),
                              const SizedBox(height: 8),
                              Text(
                                b['displayName'] ?? b['name'] ?? 'Badge',
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatColumn(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(fontSize: 13, color: Colors.grey[600], fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget _buildResumeViewer(dynamic resumeUrl) {
    if (resumeUrl == null || resumeUrl.toString().trim().isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.description_outlined, size: 60, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'No resume uploaded',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    try {
      final urlString = resumeUrl.toString();
      if (urlString.startsWith('http')) {
        return SfPdfViewer.network(
          urlString,
          canShowScrollHead: false,
          canShowScrollStatus: false,
        );
      } else {
        return Center(
          child: Text('Invalid resume URL format:\n$urlString', textAlign: TextAlign.center),
        );
      }
    } catch (e) {
      return Center(
        child: Text('Error loading resume:\n${e.toString()}', textAlign: TextAlign.center),
      );
    }
  }
}
