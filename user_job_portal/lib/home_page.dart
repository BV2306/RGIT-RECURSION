import 'package:flutter/material.dart';
import 'package:user_job_portal/Bottom_Bar/applied_jobs.dart';
import 'package:user_job_portal/Bottom_Bar/interview_prep.dart';
import 'package:user_job_portal/Bottom_Bar/job_exploration.dart';
import 'package:user_job_portal/Bottom_Bar/resume_to_about.dart';
import 'package:user_job_portal/alert_engine/job_alert_engine_screen.dart';
import 'package:user_job_portal/interview/interview.dart';
import 'package:user_job_portal/services/Meetings.dart';
// Create these files



class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;

  // The 3 screens you requested
  final List<Widget> _pages = [
    const JobExplorationPage(),
    const MyApplicationsList(),
    const ResumeProfileApp(),
    const InterviewPrepPage(),
    const MyMeetingsList(),
    const JobAlertEngineScreen(),

  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack keeps the state of the pages alive (e.g. scroll position)
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        selectedItemColor: Colors.deepPurple,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed, // Necessary for 3+ items
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.explore_outlined),
            activeIcon: Icon(Icons.explore),
            label: "Explore",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment_turned_in_outlined),
            activeIcon: Icon(Icons.assignment_turned_in),
            label: "Applied",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.restaurant_menu),
            activeIcon: Icon(Icons.assignment_turned_in),
            label: "Resume",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.psychology_outlined),
            activeIcon: Icon(Icons.psychology),
            label: "AI Prep",
          ),
          // BottomNavigationBarItem(
          //   icon: Icon(Icons.psychology_outlined),
          //   activeIcon: Icon(Icons.psychology),
          //   label: "Interview Testing",
          // ),
          BottomNavigationBarItem(
            icon: Icon(Icons.psychology_outlined),
            activeIcon: Icon(Icons.psychology),
            label: "Google Meet Testing",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.psychology_outlined),
            activeIcon: Icon(Icons.psychology),
            label: "alert Engine ",
          ),
        ],
      ),
    );
  }
}