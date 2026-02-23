import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RegisterSchoolScreen extends StatefulWidget {
  const RegisterSchoolScreen({super.key});

  @override
  State<RegisterSchoolScreen> createState() => _RegisterSchoolScreenState();
}

class _RegisterSchoolScreenState extends State<RegisterSchoolScreen> {
  final schoolName = TextEditingController();
  final contact = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final phone = TextEditingController();
  final address = TextEditingController();

  bool loading = false;

  Future<void> register() async {
    if (schoolName.text.isEmpty ||
        contact.text.isEmpty ||
        email.text.isEmpty ||
        password.text.isEmpty ||
        phone.text.isEmpty ||
        address.text.isEmpty) {
      _error("Fill all fields");
      return;
    }

    if (phone.text.length != 10) {
      _error("Enter valid 10 digit phone number");
      return;
    }

    setState(() => loading = true);

    try {
      // 🔐 Create Auth account
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text.trim(),
      );

      // 💾 Save Firestore data
      await FirebaseFirestore.instance
          .collection('users')
          .doc(cred.user!.uid)
          .set({
            'role': 'school',

            // SCHOOL DATA
            'schoolName': schoolName.text.trim(),
            'contactPerson': contact.text.trim(),
            'email': email.text.trim(),
            'phone': phone.text.trim(),
            'address': address.text.trim(),

            // ✅ ADMIN APPROVAL SYSTEM
            'adminApproved': false, // ⛔ must be approved
            'createdAt': Timestamp.now(),
          });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFF16A34A),
          content: Text("Registration submitted. Await admin approval 🏫"),
        ),
      );

      Navigator.pop(context); // back to login
    } catch (e) {
      _error("Registration failed. Try again.");
    }

    setState(() => loading = false);
  }

  void _error(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(backgroundColor: const Color(0xFFB91C1C), content: Text(msg)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(title: const Text("School Registration")),

      body: Padding(
        padding: const EdgeInsets.all(24),
        child: ListView(
          children: [
            _field(schoolName, "School Name"),
            _field(contact, "Point of Contact Name"),
            _field(email, "Email"),
            _field(password, "Password", obscure: true),
            _field(phone, "Phone Number"),
            _field(address, "Address", maxLines: 2),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: loading ? null : register,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF16A34A),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: loading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text("Register School"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController c,
    String label, {
    bool obscure = false,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: c,
        obscureText: obscure,
        maxLines: maxLines,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }
}
