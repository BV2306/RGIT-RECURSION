import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import 'applicant_details_screen.dart';

class ReviewApplicationsTab extends StatefulWidget {
  const ReviewApplicationsTab({super.key});

  @override
  State<ReviewApplicationsTab> createState() => _ReviewApplicationsTabState();
}

class _ReviewApplicationsTabState extends State<ReviewApplicationsTab> {
  final FirestoreService _firestoreService = FirestoreService();
  List<Map<String, dynamic>> _jobs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadJobs();
  }

  Future<void> _loadJobs() async {
    setState(() => _isLoading = true);
    try {
      final jobs = await _firestoreService.getAllMyJobs();
      if (mounted) {
        setState(() {
          _jobs = jobs;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_jobs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_outlined, size: 72, color: Colors.blueGrey[300]),
            const SizedBox(height: 16),
            Text(
              'No Job Postings Yet',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.blueGrey[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Post a job first to review applications.',
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadJobs,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _jobs.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                'Review Applications',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.blueGrey[800],
                ),
              ),
            );
          }
          final job = _jobs[index - 1];
          return _JobApplicantsTile(
            job: job,
            firestoreService: _firestoreService,
          );
        },
      ),
    );
  }
}

class _JobApplicantsTile extends StatefulWidget {
  final Map<String, dynamic> job;
  final FirestoreService firestoreService;

  const _JobApplicantsTile({
    required this.job,
    required this.firestoreService,
  });

  @override
  State<_JobApplicantsTile> createState() => _JobApplicantsTileState();
}

class _JobApplicantsTileState extends State<_JobApplicantsTile> {
  bool _isExpanded = false;
  bool _isLoadingApplicants = false;
  List<Map<String, dynamic>> _applicants = [];
  bool _hasLoaded = false;

  Future<void> _loadApplicants() async {
    if (_hasLoaded) return;

    setState(() => _isLoadingApplicants = true);
    try {
      final applicants = await widget.firestoreService.getApplicants(
        companyName: widget.job['companyName'] ?? '',
        jobRole: widget.job['role'] ?? '',
      );
      if (mounted) {
        setState(() {
          _applicants = applicants;
          _isLoadingApplicants = false;
          _hasLoaded = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingApplicants = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Column(
        children: [
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.deepPurple.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.work, color: Colors.deepPurple, size: 24),
            ),
            title: Text(
              widget.job['role'] ?? 'Untitled',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            subtitle: Text(
              '${widget.job['educationalQualification'] ?? ''} • ${widget.job['fieldOfEducation'] ?? ''}',
              style: TextStyle(fontSize: 13, color: Colors.grey[600]),
            ),
            trailing: Icon(
              _isExpanded ? Icons.expand_less : Icons.expand_more,
              color: Colors.blueGrey,
            ),
            onTap: () {
              setState(() => _isExpanded = !_isExpanded);
              if (_isExpanded) _loadApplicants();
            },
          ),
          if (_isExpanded) _buildApplicantsList(),
        ],
      ),
    );
  }

  Widget _buildApplicantsList() {
    if (_isLoadingApplicants) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    if (_applicants.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(Icons.person_off_outlined, size: 40, color: Colors.grey[400]),
            const SizedBox(height: 8),
            Text(
              'No applications yet',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(),
          Text(
            '${_applicants.length} Applicant(s)',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.blueGrey[600],
            ),
          ),
          const SizedBox(height: 8),
          ..._applicants.map((applicant) => _buildApplicantCard(applicant)),
        ],
      ),
    );
  }

  Widget _buildApplicantCard(Map<String, dynamic> applicant) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: Colors.grey.shade200),
        borderRadius: BorderRadius.circular(10),
      ),
      color: Colors.grey[50],
      child: InkWell(
        onTap: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ApplicantDetailsScreen(
                applicant: applicant,
                companyName: widget.job['companyName'] ?? '',
                jobRole: widget.job['role'] ?? '',
              ),
            ),
          );
          if (result == true) {
            // Force reload applicants if status changed
            setState(() => _hasLoaded = false);
            _loadApplicants();
          }
        },
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                backgroundColor: Colors.blueAccent.withValues(alpha: 0.1),
                child: Text(
                  (applicant['name'] ?? 'U')[0].toUpperCase(),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.blueAccent,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      applicant['name'] ?? 'Unknown',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      applicant['id'] ?? '',
                      style: TextStyle(
                        fontSize: 13, 
                        color: Colors.blueAccent[700],
                        decoration: TextDecoration.underline,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (applicant['cgpa'] != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'CGPA: ${applicant['cgpa']}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.green[700],
                              ),
                            ),
                          ),
                        if (applicant['resumeScore'] != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.deepPurple.shade50,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Score: ${applicant['resumeScore']}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.deepPurple[700],
                              ),
                            ),
                          ),
                        if (applicant['status'] != null)
                          _buildStatusBadge(applicant['status']),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bgColor;
    Color textColor;

    switch (status.toLowerCase()) {
      case 'qualified to online interview':
      case 'qualified':
        bgColor = Colors.green.shade50;
        textColor = Colors.green[700]!;
        break;
      case 'interview scheduled':
        bgColor = Colors.indigo.shade50;
        textColor = Colors.indigo[700]!;
        break;
      case 'rejected':
        bgColor = Colors.red.shade50;
        textColor = Colors.red[700]!;
        break;
      case 'under review':
      default:
        bgColor = Colors.orange.shade50;
        textColor = Colors.orange[800]!;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: textColor,
        ),
      ),
    );
  }
}
