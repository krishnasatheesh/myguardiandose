import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async'; // For TimeoutException
import 'login_page.dart';
import 'patient_home_page.dart';
import 'guardian_home_page.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  _SplashPageState createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeAuthAndCheck();
    });
  }

  Future<void> _initializeAuthAndCheck() async {
    debugPrint('SplashPage: Starting auth initialization');
    await Future.delayed(const Duration(seconds: 1)); // Brief splash visibility

    bool authReady = false;
    try {
      await FirebaseAuth.instance.authStateChanges().first.timeout(
        const Duration(seconds: 2),
        onTimeout: () {
          debugPrint('SplashPage: Auth state timed out, forcing fallback');
        },
      ).then((user) {
        authReady = true;
        debugPrint('SplashPage: Auth state ready, user: $user');
        _checkLoginStatus();
      });
    } catch (e) {
      debugPrint('SplashPage: Auth error: $e');
      _checkLoginStatus();
    }

    if (!authReady) {
      debugPrint('SplashPage: No auth ready, navigating to LoginPage');
      _checkLoginStatus();
    }
  }

  Future<void> _checkLoginStatus() async {
    debugPrint('SplashPage: Checking login status');
    FlutterNativeSplash.remove();

    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      debugPrint('SplashPage: User found, checking credentials');
      try {
        // First, check if the user is a patient
        final patientDoc = await FirebaseFirestore.instance
            .collection('patients')
            .doc(user.uid)
            .get(const GetOptions(source: Source.serverAndCache))
            .timeout(const Duration(seconds: 2));

        if (patientDoc.exists) {
          debugPrint('SplashPage: Patient validated, navigating to PatientHomePage');
          if (mounted) {
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const PatientHomePage()));
            return;
          }
        }

        // If not a patient, check if the user is a guardian
        final guardianDoc = await FirebaseFirestore.instance
            .collection('guardians')
            .doc(user.uid)
            .get(const GetOptions(source: Source.serverAndCache))
            .timeout(const Duration(seconds: 2));

        if (guardianDoc.exists) {
          debugPrint('SplashPage: Guardian validated, navigating to GuardianHomePage');
          if (mounted) {
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const GuardianHomePage()));
            return;
          }
        }

        // If user is logged in but doesn't have a profile, log them out.
        debugPrint('SplashPage: No profile found for user, logging out and navigating to LoginPage');
        await FirebaseAuth.instance.signOut();
      } on TimeoutException {
        debugPrint('SplashPage: Firestore query timed out. Navigating to login page.');
      } catch (e) {
        debugPrint('SplashPage: Query error: $e. Navigating to login page.');
      }
    }

    debugPrint('SplashPage: No valid session, navigating to LoginPage');
    if (mounted) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF5F2),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset('assets/icon/myguardiandoselogo.png', width: 140, height: 140),
            const SizedBox(height: 25),
            Text(
              "My Guardian Dose",
              style: GoogleFonts.playfairDisplay(
                fontSize: 38,
                fontWeight: FontWeight.w900,
                color: const Color(0xFF1B2A41),
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              "Peace of mind, every dose 💊",
              textAlign: TextAlign.center,
              style: GoogleFonts.dancingScript(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: const Color(0xFFF26A6A),
              ),
            ),
            const SizedBox(height: 40),
            CircularProgressIndicator(color: const Color(0xFF6FC7C7), strokeWidth: 3),
          ],
        ),
      ),
    );
  }
}