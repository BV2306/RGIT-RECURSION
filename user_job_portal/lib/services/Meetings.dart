import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:user_job_portal/services/jitsi_service.dart';



class MyMeetingsList extends StatelessWidget {
  const MyMeetingsList({super.key});

  @override
  Widget build(BuildContext context) {
    final userEmail = FirebaseAuth.instance.currentUser?.email;
    final JitsiService jitsiService = JitsiService(); // Initialize Service

    if (userEmail == null) {
      return const Scaffold(
        body: Center(child: Text("Please log in to see meetings.")),
      );
    }

    final query = FirebaseFirestore.instance
        .collection('Candidates')
        .doc(userEmail)
        .collection('meetings')
        .orderBy('scheduledAt', descending: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text("My Scheduled Interviews"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0.5,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: query.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return const Center(child: Text("No upcoming meetings found."));
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 12),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final timestamp = data['scheduledAt'] as Timestamp?;
              final date = timestamp?.toDate() ?? DateTime.now();
              final roomName = data['roomName'];

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 2,
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      leading: const CircleAvatar(
                        backgroundColor: Colors.black,
                        child: Icon(Icons.videocam, color: Colors.white),
                      ),
                      title: Text(
                        "${data['companyName']} - ${data['jobRole']}",
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("📅 ${DateFormat('MMM dd, yyyy - hh:mm a').format(date)}"),
                            const SizedBox(height: 4),
                            Text(
                              "Status: ${data['status']?.toUpperCase()}",
                              style: TextStyle(
                                color: data['status'] == 'scheduled' ? Colors.green : Colors.grey,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // JOIN BUTTON SECTION
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: roomName == null 
                            ? null 
                            : () async {
                                await jitsiService.joinMeeting(
                                  roomName: roomName,
                                  displayName: userEmail.split('@')[0],
                                  email: userEmail,
                                );
                              },
                          icon: const Icon(Icons.play_arrow),
                          label: const Text("JOIN INTERVIEW NOW"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blueAccent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}