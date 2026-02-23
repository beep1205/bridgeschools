import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'school_dashboard.dart';
import 'login_screen.dart';

class VerificationPendingScreen extends StatefulWidget {
  const VerificationPendingScreen({super.key});

  @override
  State<VerificationPendingScreen> createState() =>
      _VerificationPendingScreenState();
}

class _VerificationPendingScreenState extends State<VerificationPendingScreen> {
  bool checking = true;
  bool approved = false;

  @override
  void initState() {
    super.initState();
    _startApprovalListener();
  }

  // 🔄 Auto check approval in realtime
  void _startApprovalListener() {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    FirebaseFirestore.instance.collection('users').doc(uid).snapshots().listen((
      doc,
    ) {
      if (!doc.exists) return;

      final data = doc.data() as Map<String, dynamic>;

      final adminApproved = data['adminApproved'] ?? false;

      if (adminApproved && mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const SchoolDashboard()),
        );
      } else {
        setState(() {
          checking = false;
          approved = false;
        });
      }
    });
  }

  // 🚪 Logout option
  void _logout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),

      appBar: AppBar(
        title: const Text("Verification in Progress"),
        actions: [
          IconButton(icon: const Icon(Icons.logout), onPressed: _logout),
        ],
      ),

      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // ⏳ Icon
              const Icon(
                Icons.hourglass_top_rounded,
                size: 70,
                color: Color(0xFFF97316),
              ),

              const SizedBox(height: 25),

              const Text(
                "You're Almost There!",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              const Text(
                "Your school registration is currently under review by our admin team.\n\nYou’ll be automatically notified once approved.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),

              const SizedBox(height: 30),

              if (checking)
                const CircularProgressIndicator(color: Color(0xFFF97316)),

              const SizedBox(height: 30),

              // 🌱 Friendly footer
              const Text(
                "Thank you for helping students grow 🌱",
                style: TextStyle(
                  color: Color(0xFF16A34A),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
