import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:user_job_portal/Register.dart';
import 'package:user_job_portal/home_page.dart';
import 'package:user_job_portal/login.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Candidate Portal',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),

      // ✅ Initial screen based on auth state
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          // ✅ If logged in → Home
          if (snapshot.hasData) {
            return const HomePage();
          }

          // ❗ If not logged in → Login
          return const LoginPage();
        },
      ),

      // ✅ ALL ROUTES DEFINED HERE
      routes: {
        '/login': (context) => const LoginPage(),
        '/register': (context) => RegisterPage(),

        // 🔥 IMPORTANT FIX
        '/main': (context) => const HomePage(), // <-- ADD THIS

        '/home': (context) => const HomePage(), // optional (you can keep both)
      },

      // ✅ Safety fallback (prevents crash)
      onUnknownRoute: (settings) {
        return MaterialPageRoute(
          builder: (context) => const LoginPage(),
        );
      },
    );
  }
}