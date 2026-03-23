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
        body: Center(child: Text("Please log in to view applications.")),
      );
    }

    final query = FirebaseFirestore.instance
        .collection('Candidates')
        .doc(userEmail)
        .collection('applications')
        .orderBy('appliedAt', descending: true);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Job Applications"),
        elevation: 0.5,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: query.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;
          if (docs.isEmpty) return const Center(child: Text("No applications yet."));

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 10),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final appliedDate = (data['appliedAt'] as Timestamp).toDate();
              final status = data['status'] ?? "Under Review";

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                child: ListTile(
                  onTap: () {
                    // 2. NAVIGATE TO THE SEPARATE DETAIL SCREEN
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ApplicationDetailScreen(applicationData: data),
                      ),
                    );
                  },
                  contentPadding: const EdgeInsets.all(16),
                  leading: const CircleAvatar(
                    backgroundColor: Colors.blueGrey,
                    child: Icon(Icons.business_center, color: Colors.white),
                  ),
                  title: Text(
                    data['role'] ?? "Job Title",
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(data['companyName'] ?? "Company"),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.calendar_today, size: 12, color: Colors.grey[600]),
                          const SizedBox(width: 4),
                          Text(DateFormat('MMM dd, yyyy').format(appliedDate), style: const TextStyle(fontSize: 12)),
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'under review': return Colors.orange;
      case 'shortlisted for online interview': return Colors.blue;
      case 'shortlisted for hr round': return Colors.purple;
      case 'hired': return Colors.green;
      case 'rejected': return Colors.red;
      default: return Colors.grey;
    }
  }
}