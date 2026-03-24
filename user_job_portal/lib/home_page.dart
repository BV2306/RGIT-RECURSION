import 'package:curved_labeled_navigation_bar/curved_navigation_bar.dart';
import 'package:curved_labeled_navigation_bar/curved_navigation_bar_item.dart';
import 'package:flutter/material.dart';

// Your existing screen imports
import 'package:user_job_portal/Bottom_Bar/applied_jobs.dart';
import 'package:user_job_portal/Bottom_Bar/interview_prep.dart';
import 'package:user_job_portal/Bottom_Bar/job_exploration.dart';
import 'package:user_job_portal/alert_engine/job_alert_engine_screen.dart';
import 'package:user_job_portal/services/Meetings.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;
  final GlobalKey<CurvedNavigationBarState> _bottomNavigationKey = GlobalKey();

  // Mapping your 5 features
  final List<Widget> _pages = [
    const JobExplorationPage(),
    const MyApplicationsList(),
    const InterviewPrepPage(),
    const MyMeetingsList(),
    const JobAlertEngineScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // backgroundColor should usually match the bar's backgroundColor for the curve effect
      backgroundColor: const Color.fromARGB(255, 145, 50, 200), 
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: CurvedNavigationBar(
        key: _bottomNavigationKey,
        index: 0,
        items: const [
          CurvedNavigationBarItem(
            child: Icon(Icons.explore_outlined),
            label: 'Explore',
          ),
          CurvedNavigationBarItem(
            child: Icon(Icons.assignment_turned_in_outlined),
            label: 'Applied',
          ),
          CurvedNavigationBarItem(
            child: Icon(Icons.psychology_outlined),
            label: 'AI Prep',
          ),
          CurvedNavigationBarItem(
            child: Icon(Icons.video_camera_front_outlined),
            label: 'Interviews',
          ),
          CurvedNavigationBarItem(
            child: Icon(Icons.bolt_outlined),
            label: 'Engine',
          ),
          
        ],
        color: Colors.white,
        buttonBackgroundColor: Colors.white,
        backgroundColor: Colors.transparent, // Allows the body color to show through
        animationCurve: Curves.easeInOut,
        animationDuration: const Duration(milliseconds: 400),
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        letIndexChange: (index) => true,
      ),
    );
  }
}