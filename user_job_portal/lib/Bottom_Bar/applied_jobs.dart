import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:user_job_portal/Application_Tracking/Application_details.dart';

class MyApplicationsList extends StatelessWidget {
  const MyApplicationsList({super.key});

  @override
  Widget build(BuildContext context) {
    final userEmail = FirebaseAuth.instance.currentUser?.email;

    if (userEmail == null) {
      return const Scaffold(
        backgroundColor: Color(0xFFF9FAFB), // Professional light slate background
        body: Center(child: Text("Please log in to view applications.", style: TextStyle(color: Color(0xFF6B7280)))),
      );
    }

    final query = FirebaseFirestore.instance
        .collection('Candidates')
        .doc(userEmail)
        .collection('applications')
        .orderBy('appliedAt', descending: true);

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: const Text(
          "Job Applications", 
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: Color(0xFF111827))
        ),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF111827),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFE5E7EB), height: 1), // Subtle bottom border
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: query.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF4F46E5)));
          }

          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.folder_open_outlined, size: 48, color: Colors.grey[400]),
                  const SizedBox(height: 12),
                  const Text("No applications yet.", style: TextStyle(color: Color(0xFF6B7280))),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 12),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final appliedDate = (data['appliedAt'] as Timestamp).toDate();
              final status = data['status'] ?? "Under Review";

              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.02),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ListTile(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ApplicationDetailScreen(applicationData: data),
                      ),
                    );
                  },
                  contentPadding: const EdgeInsets.all(16),
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF2FF), // Soft Indigo background
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.business_center_rounded, color: Color(0xFF4F46E5)),
                  ),
                  title: Text(
                    data['role'] ?? "Job Title",
                    style: const TextStyle(
                      fontWeight: FontWeight.w700, 
                      fontSize: 16, 
                      color: Color(0xFF111827),
                      letterSpacing: -0.2,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(
                        data['companyName'] ?? "Company",
                        style: const TextStyle(color: Color(0xFF4B5563), fontSize: 14),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(Icons.event_available_outlined, size: 14, color: Color(0xFF9CA3AF)),
                          const SizedBox(width: 6),
                          Text(
                            DateFormat('MMM dd, yyyy').format(appliedDate), 
                            style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280))
                          ),
                          const Spacer(),
                          _buildStatusChip(status),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color color = _getStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08), // Very soft background
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          fontSize: 10, 
          fontWeight: FontWeight.w800, 
          color: color,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'under review': return const Color(0xFFD97706); // Professional Amber
      case 'shortlisted for online interview': return const Color(0xFF2563EB); // Professional Blue
      case 'shortlisted for hr round': return const Color(0xFF7C3AED); // Professional Violet
      case 'hired': return const Color(0xFF059669); // Professional Emerald
      case 'rejected': return const Color(0xFFDC2626); // Professional Red
      default: return const Color(0xFF6B7280); // Slate Grey
    }
  }
}