import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ApplicationDetailScreen extends StatelessWidget {
  final Map<String, dynamic> applicationData;

  const ApplicationDetailScreen({super.key, required this.applicationData});

  @override
  Widget build(BuildContext context) {
    final List<String> stages = [
      "Application Submitted",
      "Under Review",
      "Qualified to Online Interview",
      "Interview Scheduled",
      "Hired"
    ];

    String currentStatus = applicationData['status'] ?? "Under Review";
    int currentStepIndex = stages.indexWhere(
        (s) => s.toLowerCase() == currentStatus.toLowerCase());
    
    if (currentStepIndex == -1) currentStepIndex = 1;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB), // Clean neutral background
      appBar: AppBar(
        title: const Text("Status Tracker", style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF111827),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFE5E7EB), height: 1),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            // Header Section
            Container(
              width: double.infinity,
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF2FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      "APPLICATION DETAILS",
                      style: TextStyle(color: Color(0xFF4F46E5), fontWeight: FontWeight.w800, fontSize: 10, letterSpacing: 1.2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    applicationData['role'] ?? "Role Not Specified",
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Color(0xFF111827), letterSpacing: -0.5),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.business_rounded, size: 20, color: Color(0xFF6B7280)),
                      const SizedBox(width: 8),
                      Text(
                        applicationData['companyName'] ?? "Company Name",
                        style: const TextStyle(fontSize: 16, color: Color(0xFF4B5563), fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Timeline Section
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Progress Timeline",
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF111827)),
                  ),
                  const SizedBox(height: 32),
                  ListView.builder(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: stages.length,
                    itemBuilder: (context, index) {
                      bool isCompleted = index <= currentStepIndex;
                      bool isCurrent = index == currentStepIndex;
                      bool isLast = index == stages.length - 1;

                      return IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Timeline visual (Circle and Line)
                            Column(
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 500),
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: isCompleted ? const Color(0xFF4F46E5) : Colors.white,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isCompleted ? const Color(0xFF4F46E5) : const Color(0xFFD1D5DB),
                                      width: 2,
                                    ),
                                    boxShadow: isCurrent ? [BoxShadow(color: const Color(0xFF4F46E5).withOpacity(0.3), blurRadius: 10, spreadRadius: 2)] : [],
                                  ),
                                  child: isCompleted
                                      ? const Icon(Icons.check, size: 16, color: Colors.white)
                                      : null,
                                ),
                                if (!isLast)
                                  Expanded(
                                    child: Container(
                                      width: 2,
                                      margin: const EdgeInsets.symmetric(vertical: 4),
                                      color: isCompleted ? const Color(0xFF4F46E5) : const Color(0xFFE5E7EB),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(width: 16),
                            // Content
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    stages[index],
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: isCompleted ? FontWeight.w700 : FontWeight.w500,
                                      color: isCompleted ? const Color(0xFF111827) : const Color(0xFF9CA3AF),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  if (index == 0)
                                    Text(
                                      "Submitted on ${DateFormat('dd MMM yyyy').format((applicationData['appliedAt'] as Timestamp).toDate())}",
                                      style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                                    ),
                                  if (isCurrent)
                                    Container(
                                      margin: const EdgeInsets.only(top: 6),
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFECFDF5),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        "ACTIVE STAGE",
                                        style: TextStyle(fontSize: 10, color: Color(0xFF059669), fontWeight: FontWeight.w800),
                                      ),
                                    ),
                                  const SizedBox(height: 28), // Vertical padding between stages
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}