import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ApplicationDetailScreen extends StatelessWidget {
  final Map<String, dynamic> applicationData;

  const ApplicationDetailScreen({super.key, required this.applicationData});

  @override
  Widget build(BuildContext context) {
    // These are the stages you requested for the timeline
    final List<String> stages = [
      "Application Submitted",
      "Under Review",
       "Qualified to Online Interview",
       "Interview Scheduled",
       "Hired"
    ];

    // Get current status from Firestore data
    String currentStatus = applicationData['status'] ?? "Under Review";

    // Logic to calculate how many steps to highlight
    int currentStepIndex = stages.indexWhere(
        (s) => s.toLowerCase() == currentStatus.toLowerCase());
    
    // Fallback: If status isn't in our list, we show at least the first two steps
    if (currentStepIndex == -1) currentStepIndex = 1;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Application Status"),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Job & Company Header
            Text(
              applicationData['role'] ?? "Role Not Specified",
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              applicationData['companyName'] ?? "Company Name",
              style: TextStyle(fontSize: 18, color: Colors.blueGrey[600]),
            ),
            const SizedBox(height: 30),
            
            const Text(
              "Progress Timeline",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.1),
            ),
            const SizedBox(height: 25),

            // The Timeline Logic
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: stages.length,
              itemBuilder: (context, index) {
                bool isCompleted = index <= currentStepIndex;
                bool isLast = index == stages.length - 1;

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Dot and Line Column
                    Column(
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: isCompleted ? Colors.green : Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isCompleted ? Colors.green : Colors.grey[300]!,
                              width: 2,
                            ),
                          ),
                          child: isCompleted
                              ? const Icon(Icons.check, size: 16, color: Colors.white)
                              : null,
                        ),
                        if (!isLast)
                          Container(
                            width: 2,
                            height: 45, // Length of the line between steps
                            color: isCompleted ? Colors.green : Colors.grey[200],
                          ),
                      ],
                    ),
                    const SizedBox(width: 20),
                    // Status Description Column
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            stages[index],
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: isCompleted ? FontWeight.bold : FontWeight.normal,
                              color: isCompleted ? Colors.black87 : Colors.grey[400],
                            ),
                          ),
                          const SizedBox(height: 4),
                          // Extra info for specific steps
                          if (index == 0)
                            Text(
                              "Submitted: ${DateFormat('dd MMM yyyy').format((applicationData['appliedAt'] as Timestamp).toDate())}",
                              style: const TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                          if (index == currentStepIndex)
                            const Text(
                              "Your application is currently at this stage.",
                              style: TextStyle(fontSize: 12, color: Colors.green, fontWeight: FontWeight.w500),
                            ),
                          const SizedBox(height: 25), // Space to align with line height
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}