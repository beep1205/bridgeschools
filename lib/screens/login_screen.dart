import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// WEB SAFE Google Sign-In
import 'package:firebase_auth/firebase_auth.dart' as fbAuth;

import 'donor_dashboard.dart';
import 'school_dashboard.dart';
import 'admin_dashboard.dart';
import 'register_school_screen.dart';
import 'verification_pending_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool isLoading = false;

  // ================= GOOGLE LOGIN (WEB SAFE) =================
  Future<void> signInWithGoogle() async {
    try {
      final auth = FirebaseAuth.instance;

      // ✅ Works on Web + Mobile
      final provider = GoogleAuthProvider();

      final result = await auth.signInWithPopup(provider);
      final user = result.user;

      if (user == null) return;

      final uid = user.uid;
      final docRef = FirebaseFirestore.instance.collection('users').doc(uid);
      final doc = await docRef.get();

      // 🆕 First login → create donor automatically
      if (!doc.exists) {
        await docRef.set({
          'role': 'donor',
          'name': user.displayName,
          'email': user.email,
          'photo': user.photoURL,
          'status': 'approved', // donors auto-approved
          'createdAt': Timestamp.now(),
        });
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const DonorDashboard()),
      );
    } catch (e) {
      _error("Google login failed");
    }
  }

  // ================= EMAIL LOGIN (School/Admin) =================
  Future<void> loginUser() async {
    setState(() => isLoading = true);

    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      final uid = cred.user!.uid;

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      final data = doc.data() as Map<String, dynamic>;
      final role = data['role'];

      // ================= ADMIN =================
      if (role == 'admin') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AdminDashboard()),
        );
        return;
      }

      // ================= SCHOOL =================
      if (role == 'school') {
        if (data['status'] != 'approved') {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => const VerificationPendingScreen(),
            ),
          );
          return;
        }

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const SchoolDashboard()),
        );
        return;
      }
    } catch (e) {
      _error("Login failed. Check credentials.");
    }

    setState(() => isLoading = false);
  }

  void _error(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(backgroundColor: const Color(0xFFB91C1C), content: Text(msg)),
    );
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              const Icon(
                Icons.volunteer_activism,
                size: 70,
                color: Color(0xFFF97316),
              ),
              const SizedBox(height: 20),

              const Text(
                "Welcome Back!",
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 30),

              // ================= GOOGLE LOGIN =================
              ElevatedButton.icon(
                onPressed: signInWithGoogle,
                icon: const Icon(Icons.login),
                label: const Text("Continue with Google (Donors)"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  minimumSize: const Size(double.infinity, 50),
                ),
              ),

              const SizedBox(height: 30),

              const Divider(),

              const SizedBox(height: 20),

              // ================= EMAIL LOGIN =================
              const Text("School / Admin Login"),

              const SizedBox(height: 12),

              TextField(
                controller: emailController,
                decoration: const InputDecoration(labelText: "Email"),
              ),
              const SizedBox(height: 12),

              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: "Password"),
              ),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isLoading ? null : loginUser,
                  child: isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("Login"),
                ),
              ),

              const SizedBox(height: 10),

              // ✅ FIXED: Direct School Registration
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const RegisterSchoolScreen(),
                    ),
                  );
                },
                child: const Text("Register School"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
